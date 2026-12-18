"""RetAIn transform service — routes. See docs/architecture.md (M1) and PRD D38."""
import asyncio
import json
from contextlib import asynccontextmanager

import jwt
from fastapi import BackgroundTasks, Depends, FastAPI, HTTPException
from fastapi.sse import EventSourceResponse, ServerSentEvent
from pydantic import BaseModel, Field

from . import anatomy, auth, db, dictionary, discover, engine, points, practice, rarity, stats
from .config import DAILY_CAP, DISCOVER_POOL, MAX_CHARS, MIN_WORDS


@asynccontextmanager
async def lifespan(app: FastAPI):
    db.init()
    con = db.connect()  # cards from before D61 get their rarity, before D89 their synonyms (local data, no model)
    rarity.backfill(con)
    dictionary.backfill_synonyms(con)
    loaded = discover.load_pool(con, DISCOVER_POOL)   # D97: the labelled pool, once per build
    if loaded:
        print(f"[service] discover pool: {loaded} words from {DISCOVER_POOL.name}")
    con.close()
    # Recovery: a piece caught mid-generation by a restart is re-queued (generation is idempotent).
    con = db.connect()
    try:
        stuck = [r["id"] for r in con.execute(
            "SELECT id FROM pieces WHERE status IN ('queued','generating','checking','regenerating','repairing')")]
        for pid in stuck:
            con.execute("UPDATE pieces SET status='queued' WHERE id=?", (pid,))
        con.commit()
    finally:
        con.close()
    for pid in stuck:
        print(f"[service] re-queued {pid} after restart")
        engine.enqueue(pid)
    yield


app = FastAPI(title="RetAIn service", version="0.1", lifespan=lifespan)


# ---------------------------------------------------------------- auth

class AppleSignIn(BaseModel):
    identity_token: str
    nonce: str | None = None


@app.post("/v1/auth/apple")
def auth_apple(body: AppleSignIn):
    try:
        claims = auth.verify_apple_identity_token(body.identity_token, body.nonce)
    except jwt.PyJWTError as exc:
        raise HTTPException(401, f"apple token rejected: {exc}")
    con = db.connect()
    try:
        user, created = db.upsert_user(con, claims["sub"], claims.get("email"))
        return {"token": auth.issue_session(user["id"]), "user_id": user["id"], "new_user": created}
    finally:
        con.close()


@app.get("/v1/me")
def me(user=Depends(auth.current_user)):
    con = db.connect()
    try:
        n_words = con.execute("SELECT COUNT(*) FROM words WHERE user_id=? AND status='learning'", (user["id"],)).fetchone()[0]
        n_pieces = con.execute("SELECT COUNT(*) FROM pieces WHERE user_id=? AND status='done'", (user["id"],)).fetchone()[0]
        spend = "SELECT COALESCE(SUM(usd),0) FROM calls WHERE user_id=? AND day LIKE ?"
        spend_today = con.execute(spend, (user["id"], user["day"])).fetchone()[0]
        spend_month = con.execute(spend, (user["id"], user["day"][:7] + "%")).fetchone()[0]
        return {"user_id": user["id"], "email": user["email"], "learning_words": n_words, "pieces": n_pieces,
                "spend_today_usd": round(spend_today, 4), "spend_month_usd": round(spend_month, 4),
                "day": user["day"], "next_day_at": user["next_day_at"], "tz": user["tz"]}
    finally:
        con.close()


# ---------------------------------------------------------------- words

class WordIn(BaseModel):
    word: str = Field(min_length=1, max_length=60)
    definition: str | None = None
    pos: str | None = None
    via: str | None = Field(None, max_length=60)  # D92: saved from this word's synonyms; kept from the first save


class LookupIn(BaseModel):
    word: str = Field(min_length=1, max_length=60)


class WordPatch(BaseModel):
    """Send only what changes. `note` is the user's own (D59): blank clears it; never sent to a model."""
    status: str | None = Field(None, pattern="^(learning|retained|archived)$")  # archived: builds before D62
    note: str | None = Field(None, max_length=1000)


def with_cards(con, rows: list, counts: dict = None) -> list:
    """Word rows as the app sees them: + the shared card (D48), + unverified, + servings."""
    cards = dictionary.cards(con, {r["lexicon_id"] for r in rows})
    return [r | {"card": cards.get(r["lexicon_id"]), "unverified": not r["lexicon_id"] and not r["definition"]}
            | ({"servings": counts.get(r["word"], 0)} if counts is not None else {}) for r in rows]


@app.get("/v1/words")
def list_words(user=Depends(auth.current_user)):
    con = db.connect()
    try:
        rows = [dict(r) for r in con.execute("SELECT * FROM words WHERE user_id=? AND status!='deleted' ORDER BY id",
                                             (user["id"],))]
        return {"words": with_cards(con, rows, db.serving_counts(con, user["id"]))}
    finally:
        con.close()


@app.post("/v1/words", status_code=201)
def add_word(body: WordIn, later: BackgroundTasks, user=Depends(auth.current_user)):
    typed = dictionary.lemma(body.word.strip().lower())
    word, definition, pos, lexicon_id = typed, (body.definition or "").strip(), body.pos, None
    con = db.connect()
    try:
        existing = con.execute("SELECT * FROM words WHERE user_id=? AND word=?", (user["id"], word)).fetchone()
        if existing and not definition and existing["lexicon_id"]:
            definition, pos, lexicon_id = existing["definition"], pos or existing["pos"], existing["lexicon_id"]
        elif not definition:  # the capture flow: diagrams/flow-save-a-word.md
            word, lexicon_id, definition, calls = dictionary.build_card(con, typed, engine.model_env(), examples=False)
            db.record_calls(con, user["id"], None, calls, engine.PRICES, day=user["day"])
            if lexicon_id and not pos:
                pos = dictionary.cards(con, {lexicon_id})[lexicon_id]["senses"][0]["pos"]
            if word != typed:  # D96: corrected (aucpicious → auspicious); the row is the real word's
                existing = con.execute("SELECT * FROM words WHERE user_id=? AND word=?", (user["id"], word)).fetchone()
        # saved again: back to learning; a deleted word starts fresh (D62: no old note, schedule or date);
        # a retained one starts its schedule over (D71) and keeps its note and date
        con.execute("INSERT INTO words (user_id, word, pos, definition, status, added, lexicon_id, day, via, typed) "
                    "VALUES (?,?,?,?,?,?,?,?,?,?) ON CONFLICT(user_id, word) DO UPDATE SET status='learning', "
                    "typed=excluded.typed, "
                    "via=CASE WHEN words.status='deleted' THEN excluded.via ELSE words.via END, "
                    "pos=excluded.pos, definition=excluded.definition, lexicon_id=excluded.lexicon_id, "
                    "note=CASE WHEN words.status='deleted' THEN NULL ELSE words.note END, "
                    "box=CASE WHEN words.status IN ('deleted', 'retained') THEN 0 ELSE words.box END, "
                    "due_day=CASE WHEN words.status IN ('deleted', 'retained') THEN NULL ELSE words.due_day END, "
                    "added=CASE WHEN words.status='deleted' THEN excluded.added ELSE words.added END, "
                    "day=CASE WHEN words.status='deleted' THEN excluded.day ELSE words.day END",
                    (user["id"], word, pos, definition, "learning", db.now(), lexicon_id, user["day"],
                     (body.via or "").strip().lower() or None, typed if word != typed else None))
        row = dict(con.execute("SELECT * FROM words WHERE user_id=? AND word=?", (user["id"], word)).fetchone())
        if existing is None:  # word history (D74), committed with the save
            stats.log_word(con, user, row["id"], "added", None, "learning", None, 0)
        elif existing["status"] != "learning":
            stats.log_word(con, user, row["id"], "saved-again", existing["status"], "learning",
                           existing["box"], row["box"])
        con.commit()
        if lexicon_id:  # save first, write later: the examples after the reply (none to write: no model call)
            later.add_task(_write_examples, lexicon_id, user["id"], user["day"])
            later.add_task(_write_anatomy, lexicon_id, user["id"], user["day"])
        return with_cards(con, [row])[0]
    finally:
        con.close()


def _write_examples(lexicon_id: int, user_id: str, day: str) -> None:
    """A saved card's model examples, written after the save replied. Idempotent: only meanings still
    without examples; a card opened before this finishes asks for them itself (POST /v1/lookup)."""
    con = db.connect()
    try:
        headword = con.execute("SELECT headword FROM lexicon WHERE id=?", (lexicon_id,)).fetchone()[0]
        calls = dictionary.write_examples(con, lexicon_id, headword, engine.model_env())
        db.record_calls(con, user_id, None, calls, engine.PRICES, day=day)
        con.commit()
    finally:
        con.close()


def _write_anatomy(lexicon_id: int, user_id: str, day: str) -> None:
    """How the saved word is built (D103), written after the save replied; once per card, shared."""
    con = db.connect()
    try:
        db.record_calls(con, user_id, None, anatomy.write(con, lexicon_id, engine.model_env()), engine.PRICES, day=day)
        con.commit()
    finally:
        con.close()


def _looked_up(con, user, word: str) -> dict:
    """The lookup response: the card, and the user's own row for it if they've saved it (any form of it)."""
    found = dictionary.look_up(con, word)
    if not found:
        raise HTTPException(404, "not in the dictionary")
    card, _ = found
    saved = con.execute("SELECT id, status FROM words WHERE user_id=? AND word IN (?, ?) AND status!='deleted'",
                        (user["id"], dictionary.lemma(word), card["headword"])).fetchone()
    return {"card": card, "saved": dict(saved) if saved else None}


# ---------------------------------------------------------------- discover words (D97)

class DiscoverIn(BaseModel):
    verdict: str = Field(pattern="^(retained|skipped|known)$")
    source: str | None = Field(None, max_length=20)   # community | taste | horizon, as the card said
    via: str | None = Field(None, max_length=60)      # a taste card's "because" word: kept on the saved word (D92)


@app.get("/v1/discover/next")
def discover_next(limit: int = 5, exclude: str = "", user=Depends(auth.current_user)):
    """D97: the deck's next cards: community (saved by ≥ 5 other readers), then taste cards (like the reader's own
    words) alternating with horizon cards (any theme, at their level). Each card is the word's card as a lookup shows
    it (no model call), `sense` marks the meaning to show. `exclude`: comma-separated words the phone already holds.
    `words` counts the reader's words."""
    con = db.connect()
    try:
        held = [w.strip().lower() for w in exclude.split(",") if w.strip()][:40]
        rows = discover.next_cards(con, user["id"], max(1, min(limit, 20)), held, day=user["day"])
        words = con.execute("SELECT COUNT(*) FROM words WHERE user_id=? AND status!='deleted'", (user["id"],)).fetchone()[0]
        return {"cards": [discover.card_for(con, r) for r in rows], "words": words}
    finally:
        con.close()


@app.post("/v1/discover/{word}")
def discover_swipe(word: str, body: DiscoverIn, later: BackgroundTasks, user=Depends(auth.current_user)):
    """D97: the reader's verdict on a deck card. Retained → saved like any added word (D95: replies at once, examples
    after); skipped / known → only recorded. Either way the word never shows again. 404 for a word not in the pool."""
    word = word.strip().lower()
    con = db.connect()
    try:
        if not discover.in_pool(con, word):
            raise HTTPException(404, "not in the discover pool")
        discover.record(con, user["id"], word, body.verdict, body.source, user["day"], db.now())
        con.commit()
    finally:
        con.close()
    saved = add_word(WordIn(word=word, via=body.via), later, user) if body.verdict == "retained" else None
    return {"word": word, "verdict": body.verdict, "saved": saved}


@app.get("/v1/dictionary")
def dictionary_search(q: str, user=Depends(auth.current_user)):
    """D94: the Words tab's search, when the user hasn't saved what they typed: dictionary words to look up
    (then GET /v1/lookup) before retaining. `saved` marks the ones they already have. No model call."""
    con = db.connect()
    try:
        saved = {r[0] for r in con.execute("SELECT word FROM words WHERE user_id=? AND status!='deleted'", (user["id"],))}
        return {"results": [r | {"saved": r["headword"] in saved} for r in dictionary.search(q[:60])]}
    finally:
        con.close()


@app.get("/v1/lookup")
def look_up(word: str, user=Depends(auth.current_user)):
    """D92: a word's card without saving it, at once (no model call): meanings, rarity, and the examples when
    the shared card already has them. 404 when the reference dictionary doesn't have the word."""
    con = db.connect()
    try:
        return _looked_up(con, user, word.strip().lower()[:60])
    finally:
        con.close()


@app.post("/v1/lookup")
def look_up_with_examples(body: LookupIn, user=Depends(auth.current_user)):
    """D92 (option A): the same, after writing the shared card's examples if it had none (one model call,
    ~5 s, ~$0.0001; the card is kept, so a later save or tap is free)."""
    word = body.word.strip().lower()
    con = db.connect()
    try:
        shared = dictionary.share_card(con, word, engine.model_env())
        if shared is None:
            raise HTTPException(404, "not in the dictionary")
        db.record_calls(con, user["id"], None, shared[1], engine.PRICES, day=user["day"])
        con.commit()
        return _looked_up(con, user, word)
    finally:
        con.close()


@app.patch("/v1/words/{word_id}")
def patch_word(word_id: int, body: WordPatch, user=Depends(auth.current_user)):
    con = db.connect()
    try:
        sent = {k: getattr(body, k) for k in body.model_fields_set}
        if not sent or sent.get("status", "") is None:
            raise HTTPException(422, "send a status or a note")
        if "note" in sent:
            sent["note"] = (sent["note"] or "").strip() or None
        if sent.get("status") == "archived":  # an app build from before D62: Archive meant what Delete means now
            sent["status"] = "deleted"
        was = con.execute("SELECT status, box FROM words WHERE id=? AND user_id=?", (word_id, user["id"])).fetchone()
        if sent.get("status") == "learning" and was and was["status"] == "retained":
            sent |= {"box": 0, "due_day": None}  # D71: learning it again starts over, like a newly saved word
        cur = con.execute(f"UPDATE words SET {', '.join(f'{k}=?' for k in sent)} WHERE id=? AND user_id=? "
                          "AND status!='deleted'", (*sent.values(), word_id, user["id"]))
        if cur.rowcount == 0:
            con.rollback()
            raise HTTPException(404, "no such word")
        new = sent.get("status")
        if new and new != was["status"]:  # word history (D74), committed with the change
            kind = {"retained": "retained", "deleted": "deleted"}.get(new, "learn-again")
            stats.log_word(con, user, word_id, kind, was["status"], new, was["box"], sent.get("box", was["box"]))
        con.commit()
        return with_cards(con, [dict(con.execute("SELECT * FROM words WHERE id=?", (word_id,)).fetchone())])[0]
    finally:
        con.close()


@app.delete("/v1/words/{word_id}")
def delete_word(word_id: int, user=Depends(auth.current_user)):
    """D62: a soft delete. The word disappears for the user (list, practice, rewrites, widget); its
    history stays. Saving it again starts fresh."""
    con = db.connect()
    try:
        was = con.execute("SELECT status, box FROM words WHERE id=? AND user_id=?", (word_id, user["id"])).fetchone()
        cur = con.execute("UPDATE words SET status='deleted' WHERE id=? AND user_id=? AND status!='deleted'",
                          (word_id, user["id"]))
        if cur.rowcount == 0:
            con.rollback()
            raise HTTPException(404, "no such word")
        stats.log_word(con, user, word_id, "deleted", was["status"], "deleted", was["box"], was["box"])
        con.commit()
        return with_cards(con, [dict(con.execute("SELECT * FROM words WHERE id=?", (word_id,)).fetchone())])[0]
    finally:
        con.close()


# ---------------------------------------------------------------- practice (D53, D56)

class FillIn(BaseModel):
    word_id: int
    answer: str = Field(min_length=1, max_length=60)
    seconds: float | None = None   # from the exercise appearing to this answer (D74)


class HintIn(BaseModel):
    word_id: int


class HangmanIn(BaseModel):
    word_id: int
    guesses: list[str] = Field(max_length=26)   # letters in the order tapped (D69)
    hint: bool = False
    seconds: float | None = None


class WriteIn(BaseModel):
    word_id: int
    answer: str = Field(min_length=1, max_length=400)   # a sentence with the word, or what it means (D78)
    hint: str | None = Field(default=None, pattern="^(meaning|note)$")   # the last hint opened before answering
    seconds: float | None = None


class RoundIn(BaseModel):
    part: str | None = Field(default=None, pattern="^(today|ahead)$")  # ignored since D66: one list
    exercise: str | None = Field(default=None, pattern="^(write|fill|hangman)$")  # D79: the round is this exercise's own


@app.get("/v1/practice/today")
def practice_today(user=Depends(auth.current_user)):
    """The day's set so far + how many words of the list are left (D66); the first call of the user's
    day prepares round one (a few seconds when fill-in sentences have to be written)."""
    con = db.connect()
    try:
        return practice.today_set(con, user, engine.model_env())
    finally:
        con.close()


@app.post("/v1/practice/round")
def practice_round(body: RoundIn, user=Depends(auth.current_user)):
    """The next round of one exercise: words no exercise has had today first (D79) → the whole set. Without an
    exercise (app builds before D79): the next words of the one prioritised list (D66), claimed by none."""
    con = db.connect()
    try:
        if body.exercise:
            return practice.claim_round(con, user, engine.model_env(), body.exercise)
        return practice.add_round(con, user, engine.model_env())
    finally:
        con.close()


def _practice_item(con, user, word_id: int) -> dict:
    try:
        return practice.item_of(con, user, word_id)
    except KeyError:
        raise HTTPException(404, "that word isn't in today's practice")


@app.post("/v1/practice/fill")
def practice_fill(body: FillIn, user=Depends(auth.current_user)):
    con = db.connect()
    try:
        item = _practice_item(con, user, body.word_id)
        if not item.get("fill"):
            raise HTTPException(409, "no fill-in for this word today")
        result = practice.check_fill(item, body.answer)
        practice.record(con, user, item, "fill", body.answer.strip(), result, seconds=body.seconds)  # every try is a row (D58)
        return result | {"points": points.summary(con, user)}   # D76: the app shows what this answer added
    finally:
        con.close()


@app.post("/v1/practice/hint")
def practice_hint(body: HintIn, user=Depends(auth.current_user)):
    """The fill-in Hint (D58): the word among lookalikes, for the client to show as pills."""
    con = db.connect()
    try:
        item = _practice_item(con, user, body.word_id)
        if not item.get("fill"):
            raise HTTPException(409, "no fill-in for this word today")
        options, calls = practice.hint(con, user, body.word_id, engine.model_env())
        db.record_calls(con, user["id"], None, calls, practice.prices(), day=user["day"])
        return {"options": options}
    finally:
        con.close()


@app.post("/v1/practice/hangman")
def practice_hangman(body: HangmanIn, user=Depends(auth.current_user)):
    """A finished hangman game (D69): the phone sends the guess log; the server re-checks it, stores the game
    and counts it on the schedule. One game per word a day."""
    con = db.connect()
    try:
        item = _practice_item(con, user, body.word_id)
        if con.execute("SELECT 1 FROM practice_attempts WHERE user_id=? AND word_id=? AND day=? AND kind='hangman'",
                       (user["id"], body.word_id, user["day"])).fetchone():
            raise HTTPException(409, "this word's hangman is already played today")
        return practice.play_hangman(con, user, item, body.guesses, body.hint, body.seconds) | {
            "points": points.summary(con, user)}
    finally:
        con.close()


@app.post("/v1/practice/write")
def practice_write(body: WriteIn, user=Depends(auth.current_user)):
    """"Use it or explain it" (D78): one answer, a sentence with the word or an explanation of what it means;
    code decides which (practice.answer_kind) and the matching judge grades it. After a hint (the meaning, then
    the user's note) only a sentence counts. The card's meanings come back so the app always shows them."""
    answer = " ".join(body.answer.split())
    if not answer:
        raise HTTPException(422, "Use the word in a sentence, or explain what it means.")
    if not practice.in_english(answer):
        raise HTTPException(422, "Answer in English.")
    con = db.connect()
    try:
        item = _practice_item(con, user, body.word_id)
        kind = practice.answer_kind(answer, item["word"])
        if body.hint and kind == "meaning":
            raise HTTPException(422, f"Use “{item['word']}” in a sentence: after a hint, only a sentence counts.")
        meanings = practice.meanings(con, body.word_id, item["definition"])
        if kind == "write":
            result, calls = practice.judge_sentence(item["word"], item["definition"], answer, engine.model_env(), meanings)
        else:
            result, calls = practice.judge_meaning(item["word"], meanings, answer, engine.model_env())
        attempt = practice.record(con, user, item, kind, answer, result | {"hint": body.hint}, seconds=body.seconds)
        db.record_calls(con, user["id"], None, calls, practice.prices(), day=user["day"], attempt_id=attempt)
        return {"kind": kind, "verdict": result["verdict"], "reason": result["reason"], "fix": result.get("fix"),
                "meanings": meanings, "points": points.summary(con, user)}
    finally:
        con.close()


# ---------------------------------------------------------------- transform

class TransformIn(BaseModel):
    text: str
    title: str | None = None
    url: str | None = None
    source: str = "app"
    meta: dict | None = None   # client diagnostics, stored verbatim
    # page metadata (Safari extension) for the reader's header; never sent to the model
    byline: str | None = None
    site_name: str | None = None
    published: str | None = None
    dek: str | None = None


def _piece_out(r) -> dict:
    d = dict(r)
    d.pop("source_text", None)
    for k in ("offered_words", "words_used"):
        d[k] = json.loads(d[k]) if d.get(k) else []
    return d


@app.post("/v1/transform", status_code=202)
def transform(body: TransformIn, user=Depends(auth.current_user)):
    text = body.text.strip()
    if len(text.split()) < MIN_WORDS:
        raise HTTPException(422, f"need at least {MIN_WORDS} words of text")
    text = text[:MAX_CHARS]
    con = db.connect()
    try:
        n_today = con.execute("SELECT COUNT(*) FROM pieces WHERE user_id=? AND day=?",
                              (user["id"], user["day"])).fetchone()[0]
        if n_today >= DAILY_CAP:
            raise HTTPException(429, f"daily cap of {DAILY_CAP} transforms reached")
        pid = db.new_id("p")
        con.execute("INSERT INTO pieces (id, user_id, created_at, day, source, title, url, source_text, status, meta, "
                    "byline, site_name, published, dek) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                    (pid, user["id"], db.now(), user["day"], body.source, (body.title or "").strip() or None,
                     (body.url or "").strip() or None, text, "queued",
                     json.dumps(body.meta) if body.meta else None,
                     *((v or "").strip()[:2000] or None for v in (body.byline, body.site_name, body.published, body.dek))))
        con.commit()
    finally:
        con.close()
    engine.enqueue(pid)
    return {"piece_id": pid, "events_url": f"/v1/transform/{pid}/events"}


@app.get("/v1/transform/{piece_id}/events", response_class=EventSourceResponse)
async def transform_events(piece_id: str, user=Depends(auth.current_user)):
    """Phases as they happen (queued → generating → checking → regenerating → repairing →
    done|failed), then the piece. Polls the row; the writer is the engine thread."""
    last = None
    for _ in range(600):  # 5 minutes at 0.5 s
        con = db.connect()
        try:
            r = con.execute("SELECT * FROM pieces WHERE id=? AND user_id=?", (piece_id, user["id"])).fetchone()
        finally:
            con.close()
        if r is None:
            yield ServerSentEvent(event="error", raw_data="no such piece")
            return
        if r["status"] != last:
            last = r["status"]
            yield ServerSentEvent(event="phase", raw_data=last)
        if last == "done":
            yield ServerSentEvent(event="piece", data=_piece_out(r))
            return
        if last == "failed":
            yield ServerSentEvent(event="error", raw_data=r["error"] or "failed")
            return
        await asyncio.sleep(0.5)
    yield ServerSentEvent(event="error", raw_data="timed out")


# ---------------------------------------------------------------- pieces & events

@app.get("/v1/pieces")
def list_pieces(limit: int = 50, user=Depends(auth.current_user)):
    con = db.connect()
    try:
        rows = con.execute("SELECT id, created_at, source, title, url, words_used, status, latency_ms, cost_usd "
                           "FROM pieces WHERE user_id=? ORDER BY created_at DESC LIMIT ?", (user["id"], limit))
        out = []
        for r in rows:
            d = dict(r)
            d["words_used"] = json.loads(d["words_used"] or "[]")
            out.append(d)
        return {"pieces": out}
    finally:
        con.close()


@app.get("/v1/pieces/{piece_id}")
def get_piece(piece_id: str, user=Depends(auth.current_user)):
    con = db.connect()
    try:
        r = con.execute("SELECT * FROM pieces WHERE id=? AND user_id=?", (piece_id, user["id"])).fetchone()
        if r is None:
            raise HTTPException(404, "no such piece")
        return _piece_out(r)
    finally:
        con.close()


class TapIn(BaseModel):
    word: str


@app.post("/v1/pieces/{piece_id}/taps", status_code=201)
def tap(piece_id: str, body: TapIn, user=Depends(auth.current_user)):
    con = db.connect()
    try:
        if con.execute("SELECT 1 FROM pieces WHERE id=? AND user_id=?", (piece_id, user["id"])).fetchone() is None:
            raise HTTPException(404, "no such piece")
        word = body.word.strip().lower()  # builds before D74; newer ones send taps through /v1/events
        words = con.execute("SELECT id, word FROM words WHERE user_id=?", (user["id"],)).fetchall()
        con.execute("INSERT INTO events (user_id, piece_id, word, word_id, kind, at, day, received_at) "
                    "VALUES (?,?,?,?,?,?,?,?)", (user["id"], piece_id, word, db.match_word(word, words), "tap",
                                                 db.now(), user["day"], db.now()))
        con.commit()
        return {"ok": True}
    finally:
        con.close()


# ---------------------------------------------------------------- events and stats (D74)

class EventsIn(BaseModel):
    """A batch from the phone's event queue. Each event: id (the phone's, so a resend is ignored), kind
    (tap | open | shown), surface (reader | practice), at (ISO time with zone), and piece_id + word (reader)
    or exercise + word_id (practice). Checked one by one, so one bad event never blocks the queue."""
    events: list[dict] = Field(max_length=500)


@app.post("/v1/events")
def post_events(body: EventsIn, user=Depends(auth.current_user)):
    con = db.connect()
    try:
        return stats.ingest(con, user, body.events)
    finally:
        con.close()


@app.get("/v1/stats")
def get_stats(user=Depends(auth.current_user)):
    """Streak, best, total days and today's activity, worked out from the logs (D74)."""
    con = db.connect()
    try:
        return stats.user_stats(con, user)
    finally:
        con.close()


@app.get("/v1/points")
def get_points(user=Depends(auth.current_user)):
    """XP (D76): today, the best day, this week and all-time, worked out from the logs."""
    con = db.connect()
    try:
        return points.summary(con, user)
    finally:
        con.close()


@app.get("/v1/words/{word_id}/stats")
def get_word_stats(word_id: int, user=Depends(auth.current_user)):
    con = db.connect()
    try:
        out = stats.word_stats(con, user, word_id)
        if out is None:
            raise HTTPException(404, "no such word")
        return out
    finally:
        con.close()


class DiagnosticIn(BaseModel):
    kind: str = Field(max_length=40)
    payload: dict


@app.post("/v1/diagnostics", status_code=201)
def diagnostics(body: DiagnosticIn, user=Depends(auth.current_user)):
    """Client-side events worth learning from (e.g. a share the extension could not use).
    Payload is metadata only — types and counts — never the shared content."""
    con = db.connect()
    try:
        con.execute("INSERT INTO diagnostics (user_id, kind, payload, at) VALUES (?,?,?,?)",
                    (user["id"], body.kind, json.dumps(body.payload)[:2000], db.now()))
        con.commit()
        return {"ok": True}
    finally:
        con.close()


@app.get("/healthz")
def healthz():
    return {"ok": True}
