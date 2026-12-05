"""Daily practice (PRD D53, D56; flows: diagrams/flow-fill-in-the-word.md, flow-use-it-or-explain-it.md).

Code owns the schedule and the fill-in check; models only write fill-in sentences (into a shared
bank, D60), judge written sentences and judge what the user says a word means (D78) (both: Jev first,
an LLM writes feedback only when needed).

One list, no limit (D66, amends D60): every learning word, prioritised: due (most overdue first), then never
practised (oldest first), then not due yet (soonest first). The user goes as far down it as they like, in rounds
of ROUND_SIZE prepared when asked; the round after is written in the background. Each word in the day's set
records whether it was due when it joined (`part`: today = due or new, ahead = not due yet) for the schedule.
Each exercise claims its own rounds (D79): it starts on words no exercise has had today, and only goes back to
words the others had once the list runs out.

Scheduling (Leitner-style expanding gaps): a word's `box` 0..4 maps to the gap before it's due
again. A miss (wrong fill-in, a sentence or meaning judged wrong, a lost hangman) sends it back to box 0, due tomorrow;
a clean pass moves it up a box; "could be better" keeps its box. A word practised before it's due never
moves up (early review helps memory less): only a miss counts (back to tomorrow). A won hangman is a clean pass
like any other (D79, amends D69); it earns less XP instead.
"""
import hashlib
import json
import re
import threading
import unicodedata
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta

import generate as G

from . import db, dictionary, lookalikes, typesafe
from .config import ROOT

ROUND_SIZE = 5                      # words per round (D60); no daily cap
PARTS = ("today", "ahead")
GAPS = [1, 3, 7, 14, 30]           # days until due again, by box
LIVES = 6                           # hangman: wrong guesses allowed, the same for every word so games compare (D69)
LETTERS = set("abcdefghijklmnopqrstuvwxyz")  # the hangman keyboard; anything else in a word is shown from the start
NATURAL_AT = 0.9                    # Jev ✓ only when this sure (TD-21: 0/35 wrong passed on the eval set)
FILL_PROMPT = (ROOT / "prompts" / "exercises" / "fill-sentence.md").read_text()
TOPICS = [t.strip() for t in (ROOT / "prompts" / "exercises" / "fill-topics.md").read_text().splitlines()
          if t.strip() and not t.startswith("#")]  # settings a word's fill-in sentences rotate through (D73)
JUDGE_PROMPT = (ROOT / "prompts" / "exercises" / "sentence-judge.md").read_text()
MEANING_PROMPT = (ROOT / "prompts" / "exercises" / "meaning-judge.md").read_text()
RIGHT_AT = 0.9                      # explanations (D78): Jev ✓ only when this sure (the eval: 0% let through)
FIX_AT = 0.5                        # D83: a usage fix Jev scores below this is not shown (TD-20, n = 62: hid 12 of 13 bad, 1 of 40 good)
BLANK = "_____"


def add_days(day: str, n: int) -> str:
    return (date.fromisoformat(day) + timedelta(days=n)).isoformat()


def stem(word: str) -> str:
    """Enough of the word to recognise its forms (bolster → bolst…, galvanize → galvaniz…)."""
    return word.lower() if len(word) <= 5 else word.lower()[:-2]


# ---------------------------------------------------------------- fill-in sentences

def _blank(sentence: str, answer: str) -> str | None:
    """The sentence with the answer blanked once, or None if it isn't there exactly once."""
    hits = list(re.finditer(rf"\b{re.escape(answer)}\b", sentence, flags=re.I))
    if len(hits) != 1:
        return None
    h = hits[0]
    return sentence[:h.start()] + BLANK + sentence[h.end():]


OFFERED = 3  # settings offered per sentence; the model picks the one where the word is most at home (D73)


def topics_for(word: str, n: int) -> list:
    """The settings offered for a word's n-th bank sentence (D73): each word walks the list from its own fixed
    start, OFFERED at a time, so its sentences land in different scenes; the model may skip settings that
    don't suit the word (one forced setting wrote "mitigate the heat of the spices")."""
    start = int(hashlib.sha1(word.lower().encode()).hexdigest()[:8], 16)
    return [TOPICS[(start + OFFERED * n + j) % len(TOPICS)] for j in range(OFFERED)]


def fill_message(word: str, definition: str, topics: list | None) -> str:
    """The writer's input; the eval sends the same."""
    return f"Target word: {word} — {definition}" + (f"\nSettings to choose from: {' | '.join(topics)}" if topics else "")


def write_sentence(word: str, definition: str, env: dict, topics: list | None = None) -> tuple:
    """Model writes one fill-in sentence in one of the settings offered; Jev checks it's natural. → (dict | None, call rows)."""
    calls = []
    try:
        raw, _ = G.call_model(FILL_PROMPT, fill_message(word, definition, topics), env, purpose="fill-sentence")
        calls = [G.last_call()]
        d = json.loads(raw[raw.index("{"):raw.rindex("}") + 1])
        sentence, answer = d["sentence"].strip(), d["answer"].strip()
        if not answer.lower().startswith(stem(word)) or not _blank(sentence, answer):
            return None, calls
        p, row = typesafe.p_natural(word, definition, sentence)
        calls.append(row)
        return ({"sentence": sentence, "answer": answer, "p_natural": p, "topic": " | ".join(topics) if topics else None}
                if p >= NATURAL_AT else None), calls
    except Exception as exc:
        print(f"[practice] fill sentence for {word!r} failed ({exc})")
        return None, calls


def model_sentence(con, user_id: str, word: str, definition: str, env: dict) -> tuple:
    """A bank sentence this user hasn't answered yet (oldest first); only when they've seen every one is a
    new one written, and it joins the bank for everyone (D60: no user data). → (dict | None, call rows)."""
    row = con.execute("SELECT id, sentence, answer FROM practice_sentences s WHERE word=? AND NOT EXISTS "
                      "(SELECT 1 FROM sentence_views v WHERE v.user_id=? AND v.sentence_id=s.id) ORDER BY id LIMIT 1",
                      (word, user_id)).fetchone()
    calls = []
    if not row:
        n = con.execute("SELECT COUNT(*) FROM practice_sentences WHERE word=?", (word,)).fetchone()[0]
        for i in range(2):  # a rejected try moves on to the next settings
            got, c = write_sentence(word, definition, env, topics_for(word, n + i))
            calls += c
            if got:
                with db._lock:
                    cur = con.execute("INSERT INTO practice_sentences (word, sentence, answer, p_natural, topic, "
                                      "created_at) VALUES (?,?,?,?,?,?)", (word, got["sentence"], got["answer"],
                                                                           got["p_natural"], got["topic"], db.now()))
                    con.commit()
                row = {"id": cur.lastrowid, **got}
                break
    if not row:
        return None, calls
    return {"text": _blank(row["sentence"], row["answer"]), "answer": row["answer"], "source": "model",
            "sentence_id": row["id"]}, calls


# ---------------------------------------------------------------- the list and its rounds

def queue(con, user_id: str, day: str, exclude=()) -> list:
    """Every learning word in priority order (D66): due (most overdue first), never practised (oldest
    first), then not due yet (soonest first); each tagged with its `part` for the schedule.
    Retained/unverified never."""
    base = "SELECT * FROM words WHERE user_id=? AND status='learning' AND definition != ''"
    due = con.execute(base + " AND due_day IS NOT NULL AND due_day <= ? ORDER BY due_day, id", (user_id, day)).fetchall()
    new = con.execute(base + " AND due_day IS NULL ORDER BY id", (user_id,)).fetchall()
    later = con.execute(base + " AND due_day > ? ORDER BY due_day, id", (user_id, day)).fetchall()
    skip, now = set(exclude), {r["id"] for r in [*due, *new]}
    return [dict(r) | {"part": "today" if r["id"] in now else "ahead"}
            for r in [*due, *new, *later] if r["id"] not in skip]


def _prepare(user_id: str, words: list, env: dict) -> tuple:
    """A fill-in sentence for each word, plus the Hint's lookalikes (D58), on four threads.
    → (fills in order, call rows)."""
    def fill_for(w):  # its own connection: SQLite connections can't be shared across threads
        c = db.connect()
        try:
            fill, calls = model_sentence(c, user_id, w["word"], w["definition"], env)
            if fill:  # the Hint's lookalikes, written once per lemma (D58)
                calls = calls + lookalikes.ensure(c, w["word"], w.get("pos"), w["definition"], env)
            return fill, calls
        finally:
            c.close()
    with ThreadPoolExecutor(4) as pool:
        out = list(pool.map(fill_for, words))
    return [f for f, _ in out], [row for _, calls in out for row in calls]


def _items(con, user_id: str, day: str) -> list | None:
    row = con.execute("SELECT items FROM practice_sets WHERE user_id=? AND day=?", (user_id, day)).fetchone()
    return json.loads(row["items"]) if row else None


def spawn(fn, *args) -> None:
    """Background work; tests swap this for a direct call."""
    threading.Thread(target=fn, args=args, daemon=True).start()


def warm(user: dict, env: dict) -> None:
    """Write the next round's sentences ahead of time, so "Next round" is instant (D60). Writes only to
    the shared bank: nothing is marked seen, so the round picks these up when it's asked for."""
    con = db.connect()
    try:
        in_set = [i["word_id"] for i in _items(con, user["id"], user["day"]) or []]
        words = queue(con, user["id"], user["day"], in_set)
        _, calls = _prepare(user["id"], words[:ROUND_SIZE], env)
        db.record_calls(con, user["id"], None, calls, prices(), day=user["day"])
    except Exception as exc:
        print(f"[practice] warming the next round failed ({exc})")
    finally:
        con.close()


def add_round(con, user: dict, env: dict) -> dict:
    """The next ROUND_SIZE words of the list join the day's set, each with a fill-in sentence, claimed by no
    exercise; then the round after is written in the background. The day's first open prepares round one; app
    builds from before D79 ask for every round this way (newer ones use claim_round)."""
    uid, day = user["id"], user["day"]
    words = queue(con, uid, day, [i["word_id"] for i in _items(con, uid, day) or []])[:ROUND_SIZE]
    fills, calls = _prepare(uid, words, env)
    with db._lock:  # re-read under the lock: a round asked for twice at once adds its words once
        items = _items(con, uid, day) or []
        have = {i["word_id"] for i in items}
        items += [{"word_id": w["id"], "word": w["word"], "definition": w["definition"], "pos": w.get("pos"),
                   "box": w["box"], "part": w["part"], "fill": f} for w, f in zip(words, fills) if w["id"] not in have]
        con.execute("INSERT INTO practice_sets (user_id, day, items, created_at) VALUES (?,?,?,?) "
                    "ON CONFLICT(user_id, day) DO UPDATE SET items=excluded.items", (uid, day, json.dumps(items), db.now()))
        con.commit()
    db.record_calls(con, uid, None, calls, prices(), day=day)
    spawn(warm, user, env)
    return get_set(con, uid, day)


EXERCISES = {"write": ("write", "meaning"), "fill": ("fill",), "hangman": ("hangman",)}  # → its attempt kinds (D78)


def _answered(con, user_id: str, day: str) -> dict:
    """{word_id: the kinds of attempt it has today}."""
    out = {}
    for a in con.execute("SELECT DISTINCT word_id, kind FROM practice_attempts WHERE user_id=? AND day=?", (user_id, day)):
        out.setdefault(a["word_id"], set()).add(a["kind"])
    return out


def _open_for(con, items: list, exercise: str, answered: dict) -> list:
    """The set's words this exercise could still do today: learning, not answered in it, and for fill-in, with a sentence."""
    ids = [i["word_id"] for i in items]
    learning = {r["id"] for r in con.execute(
        f"SELECT id FROM words WHERE status='learning' AND id IN ({','.join('?' * len(ids)) or 'NULL'})", ids)}
    return [i for i in items if i["word_id"] in learning and not answered.get(i["word_id"], set()) & set(EXERCISES[exercise])
            and (exercise != "fill" or i["fill"])]


def claim_round(con, user: dict, env: dict, exercise: str) -> dict:
    """The next round for one exercise (D79): up to ROUND_SIZE words it claims for itself (`rounds`: {exercise: its
    round number} on each item), so every exercise starts on words no exercise has had today. Order: words in the set
    nobody has claimed or answered (round one, prepared on the day's first open), then the next words of the list
    (they join the set with a fill-in sentence), then words other exercises have had, in set order (= priority). A word
    another exercise has claimed counts as had, answered or not (founder 2026-11-30). Nothing is added while this
    exercise still has a claimed word to do, so a round asked for twice is claimed once."""
    uid, day = user["id"], user["day"]
    items = _items(con, uid, day) or []
    answered = _answered(con, uid, day)
    fresh = [i for i in _open_for(con, items, exercise, answered) if not i.get("rounds") and i["word_id"] not in answered]
    words = queue(con, uid, day, [i["word_id"] for i in items])[:max(ROUND_SIZE - len(fresh), 0)]
    fills, calls = _prepare(uid, words, env) if words else ([], [])
    with db._lock:  # re-read under the lock: answers or another round may have landed meanwhile
        items = _items(con, uid, day) or []
        answered = _answered(con, uid, day)
        if not any(exercise in i.get("rounds", {}) for i in _open_for(con, items, exercise, answered)):
            have = {i["word_id"] for i in items}
            items += [{"word_id": w["id"], "word": w["word"], "definition": w["definition"], "pos": w.get("pos"),
                       "box": w["box"], "part": w["part"], "fill": f} for w, f in zip(words, fills) if w["id"] not in have]
            free = [i for i in _open_for(con, items, exercise, answered) if exercise not in i.get("rounds", {})]
            fresh = [i for i in free if not i.get("rounds") and i["word_id"] not in answered]
            had = [i for i in free if i.get("rounds") or i["word_id"] in answered]
            n = 1 + max((i["rounds"][exercise] for i in items if exercise in i.get("rounds", {})), default=0)
            for i in (fresh + had)[:ROUND_SIZE]:
                i.setdefault("rounds", {})[exercise] = n
            con.execute("INSERT INTO practice_sets (user_id, day, items, created_at) VALUES (?,?,?,?) "
                        "ON CONFLICT(user_id, day) DO UPDATE SET items=excluded.items", (uid, day, json.dumps(items), db.now()))
            con.commit()
    db.record_calls(con, uid, None, calls, prices(), day=day)
    spawn(warm, user, env)
    return get_set(con, uid, day)


def today_set(con, user: dict, env: dict) -> dict:
    """The day's set as it stands; the first call of the user's day prepares round one. A word that
    came without a fill-in sentence gets one more try in the background, once a day (D66)."""
    s = get_set(con, user["id"], user["day"])
    if s and any(not i["fill"] and not i.get("refill") for i in _items(con, user["id"], user["day"])):
        spawn(refill, user, env)
    return s or add_round(con, user, env)


def refill(user: dict, env: dict) -> None:
    """Write a fill-in sentence for each word in the day's set that has none; marks the try either way,
    so a word the checks keep rejecting costs one try a day, not one per open."""
    con = db.connect()
    try:
        uid, day = user["id"], user["day"]
        missing = [i for i in _items(con, uid, day) or [] if not i["fill"] and not i.get("refill")]
        fills, calls = _prepare(uid, missing, env)
        got = {i["word_id"]: f for i, f in zip(missing, fills)}
        with db._lock:
            items = _items(con, uid, day)
            for i in items:
                if i["word_id"] in got:
                    i["fill"], i["refill"] = got[i["word_id"]], day
            con.execute("UPDATE practice_sets SET items=? WHERE user_id=? AND day=?", (json.dumps(items), uid, day))
            con.commit()
        db.record_calls(con, uid, None, calls, prices(), day=day)
    except Exception as exc:
        print(f"[practice] refilling fill-ins failed ({exc})")
    finally:
        con.close()


def get_set(con, user_id: str, day: str) -> dict | None:
    row = con.execute("SELECT items FROM practice_sets WHERE user_id=? AND day=?", (user_id, day)).fetchone()
    if not row:
        return None
    items = json.loads(row["items"])
    in_set = [i["word_id"] for i in items]
    left = queue(con, user_id, day, in_set)  # by part only so app builds from before D66 still work
    remaining = {part: sum(w["part"] == part for w in left) for part in PARTS}
    done, fills = {}, {}
    for a in con.execute("SELECT word_id, kind, correct, verdict, reason, fix, answer FROM practice_attempts "
                         "WHERE user_id=? AND day=? ORDER BY id", (user_id, day)):
        if a["kind"] == "fill":
            fills.setdefault(a["word_id"], []).append(dict(a))
        else:
            done.setdefault(a["word_id"], {})[a["kind"]] = dict(a)
    for wid, tries in fills.items():  # D58: retries until right; done once right, ✓ only if right first time
        solved = next((t for t in tries if t["correct"]), None)
        if solved:
            done.setdefault(wid, {})["fill"] = {**solved, "correct": tries[0]["correct"]}
    live = {r["id"]: r for r in con.execute(  # read live, not from the day's snapshot: edits show at once
        f"SELECT id, status, note FROM words WHERE id IN ({','.join('?' * len(items)) or 'NULL'})",
        [i["word_id"] for i in items])}
    items = [i for i in items if not (live.get(i["word_id"]) and live[i["word_id"]]["status"] == "deleted")]  # D62
    for i in items:
        i["attempts"] = done.get(i["word_id"], {})
        i.setdefault("part", "today")  # sets from before D60
        i.setdefault("rounds", {})     # D79: the exercises that claimed it, each with its round number
        w = live.get(i["word_id"])
        i["status"], i["note"] = (w["status"], w["note"]) if w else ("learning", None)
        if i["fill"]:  # the client never needs the answer before it's solved; only its length (D65)
            wrong = [t["answer"].lower() for t in fills.get(i["word_id"], []) if not t["correct"]]
            i["fill"] = {"text": i["fill"]["text"], "source": i["fill"]["source"], "letters": len(i["fill"]["answer"]),
                         **({"hint": i["fill"]["hint"]} if i["fill"].get("hint") else {}),
                         "wrong": [{"answer": w, "meaning": meaning(w, i.get("pos"))} for w in dict.fromkeys(wrong)],
                         **({"answer": i["fill"]["answer"]} if "fill" in i["attempts"] else {})}
    return {"day": day, "items": items, "remaining": remaining}


def item_of(con, user: dict, word_id: int) -> dict:
    row = con.execute("SELECT items FROM practice_sets WHERE user_id=? AND day=?", (user["id"], user["day"])).fetchone()
    for i in json.loads(row["items"]) if row else []:
        if i["word_id"] == word_id:
            return i
    raise KeyError(word_id)


def hint(con, user: dict, word_id: int, env: dict) -> tuple:
    """The fill-in Hint (D58): the word among up to three lookalikes that don't fit this sentence.
    Kept on today's set, so asking again shows the same options at no cost. → (options, call rows)."""
    item = item_of(con, user, word_id)
    if not item["fill"]:
        raise KeyError(word_id)
    if item["fill"].get("hint"):
        return item["fill"]["hint"], []
    calls = lookalikes.ensure(con, item["word"], item.get("pos"), item["definition"], env)
    options, c = lookalikes.hint_options(item["word"], item.get("pos") or "", item["fill"]["text"],
                                         lookalikes.stored(con, item["word"]))
    with db._lock:
        row = con.execute("SELECT items FROM practice_sets WHERE user_id=? AND day=?", (user["id"], user["day"])).fetchone()
        items = json.loads(row["items"])
        for i in items:
            if i["word_id"] == word_id:
                i["fill"]["hint"] = options
        con.execute("UPDATE practice_sets SET items=? WHERE user_id=? AND day=?", (json.dumps(items), user["id"], user["day"]))
        con.commit()
    return options, calls + c


# ---------------------------------------------------------------- answers

def meaning(word: str, pos: str | None) -> str | None:
    """A wrong answer's dictionary meaning, for tap-to-see (local lookup, no model)."""
    return lookalikes.gloss(word, pos or "") or None


def check_fill(item: dict, answer: str) -> dict:
    """Code only: the blanked form is right; so is any form of the word (D58: its lemma, or an inflection
    that folds into it), with the form shown. A wrong answer doesn't reveal the word (try again, D58):
    it comes back with its own meaning when the dictionary has it."""
    given, expected = answer.strip().lower(), item["fill"]["answer"].lower()
    if given == expected:
        return {"correct": True, "expected": item["fill"]["answer"], "note": None}
    if given == item["word"].lower() or dictionary.lemma(given) == item["word"].lower():
        return {"correct": True, "expected": item["fill"]["answer"], "note": f"Right word — here it's “{item['fill']['answer']}”."}
    return {"correct": False, "answer": given, "meaning": meaning(given, item.get("pos"))}


def meanings(con, word_id: int, definition: str) -> list:
    """The word's meanings from its card, in order (D67); the shown definition when it has no card."""
    rows = con.execute("SELECT s.pos, s.gloss FROM words w JOIN senses s ON s.lexicon_id = w.lexicon_id "
                       "WHERE w.id=? ORDER BY s.ord", (word_id,)).fetchall()
    return [f"({r['pos']}) {r['gloss']}" for r in rows] or [definition]


def judge_message(word: str, meanings: list, sentence: str) -> str:
    """The sentence judge's input (D67): every meaning, so a correct use of any of them counts.
    The eval (src/evals/sentences.py) sends exactly this."""
    listed = "\n".join(f"{n}. {m}" for n, m in enumerate(meanings, 1))
    return f"Target word: {word}\nMeanings:\n{listed}\nSentence: {sentence}"


def shown_fix(d: dict, sentence: str) -> str | None:
    """The one corrected sentence the user sees (D68): when the usage is right, the grammar-polished
    sentence ("Polished:"), if it changed anything; otherwise the usage fix ("Try:")."""
    if d.get("verdict") == "natural":
        polished = (d.get("polished") or "").strip()
        same = " ".join(polished.lower().rstrip(".!?").split()) == " ".join(sentence.lower().rstrip(".!?").split())
        return None if not polished or same else polished
    return d.get("fix") or d.get("polished") or None


def fix_retry_message(user: str, raw: str, word: str) -> str:
    """The one follow-up when a fix dropped the target word (D82). The eval (src/evals/sentences.py) sends exactly this."""
    return (f"{user}\n\nYour earlier answer:\n{raw.strip()}\n\nYour fix does not use the target word \"{word}\". "
            f"Give the fix again: the smallest edit that makes the usage natural, and it must use \"{word}\" "
            f"(any form). Keep your verdict. Answer with JSON only.")


def word_fix(d: dict, sentence: str, word: str, retry) -> str | None:
    """The fix the user sees, only if it still uses their word (D82): a fix that swaps the word teaches nothing
    about it (TD-20: Gemma swapped it in 23 of 74 fixes). A dropped word on a "wrong" / "could-be-better" verdict
    gets one retry (`retry(): raw model text`); still dropped, or a polished "natural" sentence without the word
    → no fix. The verdict never changes."""
    fix = shown_fix(d, sentence)
    if not fix or uses_word(fix, word):
        return fix
    if d.get("verdict") == "natural":
        return None
    try:
        raw = retry()
        second, _ = json.JSONDecoder().raw_decode(raw[raw.index("{"):])
        fix = (second.get("fix") or "").strip() or None
    except Exception as exc:
        print(f"[practice] fix retry failed ({exc})")
        return None
    return fix if fix and uses_word(fix, word) else None


def jev_fix(fix: str | None, verdict: str, word: str, definition: str) -> tuple:
    """D83: Jev checks a usage fix ("Try:") before it's shown; below FIX_AT it isn't, since an awkward example teaches
    wrong usage. "Polished:" (natural) is not checked: the user's sentence already passed. Jev down → the fix shows
    unchecked. → (fix or None, Jev call row or None)."""
    if not fix or verdict == "natural":
        return fix, None
    try:
        p, row = typesafe.p_natural(word, definition, fix)
    except Exception as exc:
        print(f"[practice] Jev failed on the fix, shown unchecked ({exc})")
        return fix, None
    return (fix if p >= FIX_AT else None), ("fix-jev",) + tuple(row[1:])


def judge_sentence(word: str, definition: str, sentence: str, env: dict, meanings: list | None = None) -> tuple:
    """Jev first: ✓ when P(natural) ≥ NATURAL_AT (it only ever accepts, so one meaning is enough for it).
    Otherwise the LLM gives verdict, reason, fix, seeing every meaning (D67); a fix must keep the word (D82)
    and pass Jev (D83).
    Jev failing falls through to the LLM. → (result dict, call rows)."""
    calls = []
    try:
        p, row = typesafe.p_natural(word, definition, sentence)
        calls.append(row)
        if p >= NATURAL_AT:
            return {"verdict": "natural", "reason": None, "fix": None, "by": "jev", "p_natural": p}, calls
    except Exception as exc:
        print(f"[practice] Jev failed, LLM judges ({exc})")
        p = None
    user = judge_message(word, meanings or [definition], sentence)
    raw, _ = G.call_model(JUDGE_PROMPT, user, env, purpose="feedback")
    calls.append(G.last_call())
    d, _ = json.JSONDecoder().raw_decode(raw[raw.index("{"):])
    verdict = d.get("verdict") if d.get("verdict") in ("natural", "could-be-better", "wrong") else "could-be-better"

    def retry():
        text, _ = G.call_model(JUDGE_PROMPT, fix_retry_message(user, raw, word), env, purpose="feedback")
        calls.append(G.last_call())
        return text
    fix, row = jev_fix(word_fix(d | {"verdict": verdict}, sentence, word, retry), verdict, word, definition)
    calls += [row] if row else []
    return {"verdict": verdict, "reason": d.get("reason"), "fix": fix, "by": "llm", "p_natural": p}, calls


MEANING_VERDICTS = ("right", "close", "wrong")


def meaning_message(word: str, meanings: list, answer: str) -> str:
    """The meaning judge's input (D78): every meaning, so describing any of them counts.
    The eval (src/evals/meanings.py) sends exactly this."""
    listed = "\n".join(f"{n}. {m}" for n, m in enumerate(meanings, 1))
    return f"Word: {word}\nMeanings:\n{listed}\nTheir answer: {answer}"


def judge_meaning(word: str, meanings: list, answer: str, env: dict) -> tuple:
    """"What does it mean?" (D78), shaped like judge_sentence: Jev ✓ when P(right) ≥ RIGHT_AT; otherwise,
    or if Jev fails, the LLM gives verdict + reason. → (result dict, call rows)."""
    calls = []
    try:
        p, row = typesafe.p_right(word, meanings, answer)
        calls.append(row)
        if p >= RIGHT_AT:
            return {"verdict": "right", "reason": None, "by": "jev", "p_right": p}, calls
    except Exception as exc:
        print(f"[practice] Jev failed, LLM judges the meaning ({exc})")
        p = None
    raw, _ = G.call_model(MEANING_PROMPT, meaning_message(word, meanings, answer), env, purpose="meaning")
    calls.append(G.last_call())
    d, _ = json.JSONDecoder().raw_decode(raw[raw.index("{"):])
    verdict = d.get("verdict") if d.get("verdict") in MEANING_VERDICTS else "close"
    return {"verdict": verdict, "reason": d.get("reason"), "by": "llm", "p_right": p}, calls


def in_english(text: str) -> bool:
    """Code, not the model (the eval found models accept Russian answers): every letter is Latin script."""
    return all("LATIN" in unicodedata.name(c, "") for c in text if c.isalpha())


def uses_word(sentence: str, word: str) -> bool:
    return any(t.startswith(stem(word)) for t in re.findall(r"[a-z]+", sentence.lower()))


# "squander means …", "to squander is to …", "Squander: …": the word opening a definition of itself
_DEFINES = r"^\W*(?:to\s+)?{stem}[a-z]*\W*?\s*(?:means?\b|meaning\b|refers?\s+to\b|is\s+(?:when|to|like)\b|[:=\-–—])"


def answer_kind(answer: str, word: str) -> str:
    """"Use it or explain it" (D78), decided in code: an answer that uses the word is a sentence ("write"), unless it
    only opens a definition of the word ("squander means to waste"), which is an explanation ("meaning"), as is
    any answer without the word. A definition must not earn a sentence's XP."""
    defines = re.match(_DEFINES.format(stem=re.escape(stem(word))), answer.lower())
    return "write" if uses_word(answer, word) and not defines else "meaning"


def record(con, user: dict, item: dict, kind: str, answer: str, result: dict, seconds: float | None = None,
           also: tuple = ()) -> int:
    """Store the attempt (with Jev's score and who judged, for sentences and meanings) and move the word on the schedule,
    in one transaction (D74): the answer row carries the box before and after, so the log and the word's
    state never disagree. `also`: (sql, params) written in the same transaction (the hangman game) → its id."""
    hinted = item["fill"].get("hint") if kind == "fill" else result.get("hint")   # write: "meaning" | "note" (D78)
    sentence_id = item["fill"].get("sentence_id") if kind == "fill" and item.get("fill") else None
    seconds = seconds if seconds is not None and 0 <= seconds <= 3600 else None
    with db._lock:
        try:
            for sql, params in also:
                con.execute(sql, params)
            box_before = con.execute("SELECT box FROM words WHERE id=?", (item["word_id"],)).fetchone()[0]
            cur = con.execute("INSERT INTO practice_attempts (user_id, word_id, day, kind, answer, correct, verdict, "
                              "reason, fix, p_natural, judged_by, hint, created_at, box_before, sentence_id, seconds) "
                              "VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                              (user["id"], item["word_id"], user["day"], kind, answer, result.get("correct"),
                               result.get("verdict"), result.get("reason"), result.get("fix"), result.get("p_natural", result.get("p_right")),
                               result.get("by"), json.dumps(hinted) if hinted else None, db.now(), box_before,
                               sentence_id, seconds))
            if sentence_id:  # answered = seen (D60): not shown to them again
                con.execute("INSERT OR IGNORE INTO sentence_views (user_id, sentence_id, day) VALUES (?,?,?)",
                            (user["id"], sentence_id, user["day"]))
            moved = reschedule(con, user, item)
            box_after, due_after = moved or con.execute("SELECT box, due_day FROM words WHERE id=?",
                                                        (item["word_id"],)).fetchone()
            con.execute("UPDATE practice_attempts SET box_after=?, due_after=? WHERE id=?",
                        (box_after, due_after, cur.lastrowid))
            con.commit()
        except Exception:
            con.rollback()
            raise
    return cur.lastrowid


# ---------------------------------------------------------------- hangman (D69)

def hangman_result(word: str, guesses: list) -> dict:
    """Replay the phone's guess log against the word → {won, wrong}. The phone plays the game; the server
    re-checks it, so a bug can't record the wrong result. Repeats and non-letters don't count."""
    letters = {c for c in word.lower() if c in LETTERS}
    seen, wrong = set(), 0
    for g in (str(g).lower() for g in guesses):
        if g not in LETTERS or g in seen or wrong >= LIVES or letters <= seen:
            continue
        seen.add(g)
        wrong += g not in letters
    return {"won": letters <= seen and wrong < LIVES, "wrong": wrong}


def play_hangman(con, user: dict, item: dict, guesses: list, hint: bool, seconds: float | None) -> dict:
    """Store one finished game (its full log) and count it like any exercise attempt → the result."""
    r = hangman_result(item["word"], guesses)
    game = ("INSERT INTO hangman_games (user_id, word_id, day, word, guesses, wrong, hint, won, seconds, created_at) "
            "VALUES (?,?,?,?,?,?,?,?,?,?)", (user["id"], item["word_id"], user["day"], item["word"],
                                             json.dumps([str(g).lower() for g in guesses]), r["wrong"],
                                             int(hint), int(r["won"]), seconds, db.now()))
    record(con, user, item, "hangman", "".join(str(g).lower() for g in guesses), {"correct": int(r["won"])},
           seconds=seconds, also=(game,))
    return r | {"word": item["word"]}


def reschedule(con, user: dict, item: dict) -> tuple | None:
    """After every attempt, from all of today's attempts on the word (D57: either exercise counts on
    its own): a miss → box 0, due tomorrow; a "could be better" → same box; otherwise up one box.
    The base is the box when the word joined today's set, so two clean exercises are still one step.
    A fill-in is judged on its first try (D58): wrong first, right later is still a miss.
    A word that wasn't due when it joined (part "ahead") only ever moves back: a miss → tomorrow (D60, D66).
    Hangman (D69): a lost game is a miss; a won game is a clean pass like the others (D79, founder 2026-11-30:
    exercises now get different words, so a word may only meet hangman today; it earns less XP instead).
    An explanation (D78, "Use it or explain it") counts like a sentence: right → up, close → same box, wrong → miss.
    Runs inside record()'s transaction (D74) → the new (box, due), or None when the word stays put."""
    tries = {}
    for a in con.execute("SELECT kind, correct, verdict FROM practice_attempts WHERE user_id=? AND word_id=? AND day=? "
                         "ORDER BY id", (user["id"], item["word_id"], user["day"])):
        tries.setdefault(a["kind"], a)
    fill, write, hangman, meaning = (tries.get(k) for k in ("fill", "write", "hangman", "meaning"))
    box = item["box"]
    if ((fill and not fill["correct"]) or (write and write["verdict"] == "wrong") or (hangman and not hangman["correct"])
            or (meaning and meaning["verdict"] == "wrong")):
        box = 0
    elif item.get("part") == "ahead" or not (fill or write or meaning or hangman):
        return None
    elif not (write and write["verdict"] == "could-be-better" or meaning and meaning["verdict"] == "close"):
        box = min(box + 1, len(GAPS) - 1)
    due = add_days(user["day"], GAPS[box])
    con.execute("UPDATE words SET box=?, due_day=? WHERE id=?", (box, due, item["word_id"]))
    return box, due


def prices() -> dict:
    from .engine import PRICES
    return PRICES | {typesafe.MODEL: {"in": typesafe.PRICE_IN, "out": 0.0}}
