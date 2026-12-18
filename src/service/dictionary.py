"""Word cards (D48, diagrams/flow-save-a-word.md): Wiktionary for the facts, the model for
examples, a shared card per headword reused by every user.

Reference data: data/dictionary/wiktionary.db — a read-only SQLite file built once from
kaikki.org's Wiktextract English dump (CC BY-SA 4.0), one row per English entry, trimmed to
the fields a card needs (incl. editor-written synonyms, D89). It is not app state: rebuilt
wholesale when the dump is refreshed.

  python -m service.dictionary build [dump.jsonl]   build the reference file (~1 min)
  python -m service.dictionary backfill             cards for every word without one; fill
                                                    missing examples (idempotent)"""
import hashlib
import json
import pathlib
import re
import sqlite3
import sys
from functools import lru_cache

from wordfreq import get_frequency_dict, zipf_frequency

from . import db
from .config import ROOT

DICT_DIR = ROOT / "data" / "dictionary"
DICT_PATH = DICT_DIR / "wiktionary.db"
DROP = {"archaic", "obsolete", "rare", "dated"}  # senses a learner doesn't need (spike 2026-09-27)
MAX_EXAMPLE_SENSES = 5  # the model writes examples for the first five meanings; undercut has 17
MAX_SYNONYMS = 3        # pills per meaning on the card (D89)
US, UK = {"US", "General-American"}, {"UK", "Received-Pronunciation"}
# D96: a spelling Wiktionary points elsewhere is corrected when it's tagged one of these (ubiquitious,
# unincumbered), or when the main spelling is 10× more common (Zipf +1): Wiktionary calls mischevious and
# idiosyncracy "alternative forms" too, but they sit +1.9 or more below; real variants (belabor, color,
# lynchpin, licence) are within +0.6 (n=14, 2026-12-08) and stay as typed
CORRECTED = {"misspelling", "archaic", "obsolete", "nonstandard", "proscribed", "rare"}
RARER = 1.0

EXAMPLES_SYSTEM = """You write example sentences for an advanced ESL learner's vocabulary card.
You get a word and its numbered meanings. For EACH meaning, write 2 or 3 natural, modern sentences
a skilled native writer would produce, using the word in exactly that meaning (inflected forms are
fine). Vary the settings; no dictionary-style or childish sentences.
Output STRICT JSON only: {"examples": {"1": ["...", "..."], "2": ["...", "..."]}}"""

UNKNOWN_SYSTEM = """You help an advanced ESL learner who saved a word that is not in our dictionary.
Decide whether it is a real English word or established expression (including slang, new words
and informal usage) that a native speaker would recognise. Typos, random strings and words from
other languages are not real. If it is real, define it and write 2 or 3 natural, modern example
sentences.
Output STRICT JSON only:
{"real": true, "pos": "<noun|verb|adjective|adverb|phrase>", "definition": "<one plain sentence>",
 "examples": ["...", "..."]}
or {"real": false}"""


# D96: the "did they mean…?" judge for a word Wiktionary doesn't have. Candidates come from near_misses, so a
# correction is always a real dictionary word. eval-spelling tests exactly this prompt (src/evals/spelling.py).
SPELLING_SYSTEM = """A learner of English typed a word to save it, and it is not in our dictionary. You get what
they typed and up to five real dictionary words spelled similarly.
Decide which is true:
- they meant one of the listed words and mistyped it: answer that word;
- what they typed is itself a real English word or established expression (new words, slang, informal usage,
  multi-word expressions) that a native speaker would recognise: answer "real";
- anything else (random letters, a typo you can't tie to one listed word, a word from another language):
  answer "unknown".
Pick a listed word only when you're confident it's what they meant: saving the wrong word teaches the wrong
word, while "unknown" just asks them to check the spelling.
Output STRICT JSON only: {"answer": "<one listed word | real | unknown>"}"""


# D96 (eval-spelling, 2026-12-10, 134 words): a correction needs Gemma and Jev to pick the same word, Jev at
# least this sure — 1 wrong correction vs 8 for Gemma alone, at the cost of 8/78 typos left Unverified (vs 1)
JEV_SURE = 0.7


def spelling_message(typed: str, candidates: list) -> str:
    return f"TYPED: {typed}\nSIMILAR DICTIONARY WORDS: {', '.join(candidates) if candidates else '(none)'}"


# ---- reference file ------------------------------------------------------------------

def _synonyms(links: list, word: str) -> list:
    """Synonyms Wiktionary's editors wrote on this meaning (D89). Skipped: the word clusters merged in
    from Thesaurus pages (they carry `source`; 74% of links, noisy: bemoan → bitch), archaic/obsolete/
    rare/dated ones, pointers ("see Thesaurus:…") and the word itself. Wiktionary's order, no repeats."""
    out = []
    for x in links:
        w = (x.get("word") or "").strip()
        if (x.get("source") or not w or w.lower() == word or w.lower().startswith(("see ", "thesaurus:"))
                or DROP & set(x.get("tags", []))):
            continue
        if w.lower() not in {o.lower() for o in out}:
            out.append(w)
    return out


def _trim(e: dict) -> dict:
    """Keep what a card needs; the raw entry carries translations, etymology, templates…"""
    return {
        "pos": e.get("pos"),
        "senses": [{k: v for k, v in {
            "glosses": s.get("glosses"), "tags": s.get("tags"),
            "form_of": [f["word"] for f in s.get("form_of", []) if f.get("word")],
            "alt_of": [f["word"] for f in s.get("alt_of", []) if f.get("word")],
            "synonyms": _synonyms(s.get("synonyms", []), e["word"].lower()),
        }.items() if v} for s in e.get("senses", [])],
        "sounds": [{"ipa": x["ipa"], "tags": x.get("tags", [])} for x in e.get("sounds", []) if x.get("ipa")],
    }


def build(dump: pathlib.Path) -> None:
    tmp = DICT_PATH.with_suffix(".tmp")
    tmp.unlink(missing_ok=True)
    con = sqlite3.connect(tmp)
    con.executescript("CREATE TABLE entries (word TEXT NOT NULL, data TEXT NOT NULL);"
                      "CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT);")
    n = 0
    with dump.open(encoding="utf-8") as f:
        batch = []
        for line in f:
            e = json.loads(line)
            if e.get("lang_code") != "en" or not e.get("word"):
                continue
            batch.append((e["word"].lower(), json.dumps(_trim(e), separators=(",", ":"))))
            if len(batch) == 50_000:
                con.executemany("INSERT INTO entries VALUES (?,?)", batch)
                n += len(batch)
                batch = []
                print(f"  {n:,} entries", file=sys.stderr)
        con.executemany("INSERT INTO entries VALUES (?,?)", batch)
        n += len(batch)
    con.execute("CREATE INDEX idx_word ON entries (word)")
    con.execute("INSERT INTO meta VALUES ('dump', ?)", (dump.name,))
    con.execute("INSERT INTO meta VALUES ('synonyms', '1')")  # built with D89's synonyms (see backfill_synonyms)
    con.commit()
    con.close()
    tmp.replace(DICT_PATH)
    print(f"built {DICT_PATH} ({n:,} entries, {DICT_PATH.stat().st_size / 1e6:.0f} MB)")


# ---- lookup --------------------------------------------------------------------------

def _entries(con, word: str) -> list:
    return [json.loads(r[0]) for r in con.execute("SELECT data FROM entries WHERE word=?", (word,))]


def _redirect(s: dict) -> list:
    return s.get("form_of", []) + s.get("alt_of", [])


def _kept(es: list) -> list:
    """A card's meanings: Wiktionary order, minus redirects, proper names (lowercasing merges
    "Ran" the surname into "ran") and archaic/obsolete/rare/dated senses."""
    senses = [{"pos": e["pos"], "gloss": s["glosses"][-1], "tags": s.get("tags", []),
               "synonyms": ranked(s.get("synonyms", []))}
              for e in es if e["pos"] != "name" for s in e["senses"]
              if s.get("glosses") and not _redirect(s) and "form-of" not in s.get("tags", [])]
    # a heading note like "(obsolete except …)" can tag every sense (fraught): then keep them all
    return [s for s in senses if not DROP & set(s["tags"])] or senses


def ranked(words: list) -> list:
    """Most common first (wordfreq Zipf of the word or phrase as written); ties keep Wiktionary's order (D89)."""
    return sorted(words, key=lambda w: -zipf_frequency(w, "en"))


def lookup(word: str) -> dict | None:
    """Wiktionary card facts for `word`, or None. When Wiktionary's first sense is an inflection,
    spelling variant or misspelling (ran → run, belabor → belabour, ubiquitious → ubiquitous)
    and that entry exists, the card is the target's. Senses keep Wiktionary's order."""
    if not DICT_PATH.exists():
        return None
    con = sqlite3.connect(f"file:{DICT_PATH}?mode=ro", uri=True)
    try:
        dump = con.execute("SELECT value FROM meta WHERE key='dump'").fetchone()[0]
        headword, lemma, es = word, word, _entries(con, word)
        first = next((s for e in es if e["pos"] != "name" for s in e["senses"] if s.get("glosses")), {})
        target = next(iter(_redirect(first)), "").lower()
        own = _kept(es)  # a word with real meanings of its own stays itself (protracted, scathing)
        stays = len(own) >= 2 or any(s["pos"] in ("adj", "adv") for s in own)
        if target and target != word and not stays and _kept(_entries(con, target)):
            headword, es = target, _entries(con, target)
            if first.get("form_of"):  # an inflection (ran → run), not a spelling variant (belabor → belabour)
                lemma = target
        kept = _kept(es)
        if not kept:
            return None
        sounds = [x for e in es for x in e["sounds"]]
        ipa = ([x for x in sounds if US & set(x["tags"])][:1] + [x for x in sounds if UK & set(x["tags"])][:1]
               or sounds[:1])
        return {"headword": headword, "lemma": lemma, "senses": kept, "ipa": ipa, "dump": dump,
                "points_to": target if target != word else "",   # first sense is a form/variant of this (D94)
                # D96: Wiktionary calls what was typed a misspelling or an old form of the headword
                "corrects": headword != word and bool(first.get("alt_of")) and (
                    bool(CORRECTED & set(first.get("tags", [])))
                    or zipf_frequency(headword, "en") - zipf_frequency(word, "en") >= RARER),
                "source_url": f"https://en.wiktionary.org/wiki/{headword.replace(' ', '_')}"}
    finally:
        con.close()


# ---- near misses (D96) ----------------------------------------------------------------

LETTERS = "abcdefghijklmnopqrstuvwxyz"


@lru_cache(maxsize=1)
def _vocabulary() -> frozenset:
    """Single lowercase words that are both in Wiktionary and in wordfreq's list (words that occur in real
    text): ~191k, loaded once (~1 s). Rarer Wiktionary words (impervial) never become suggestions."""
    con = sqlite3.connect(f"file:{DICT_PATH}?mode=ro", uri=True)
    try:
        known = get_frequency_dict("en", "large")
        return frozenset(w for (w,) in con.execute("SELECT DISTINCT word FROM entries")
                         if w in known and w.isascii() and w.isalpha() and w.islower())
    finally:
        con.close()


def _edits(w: str) -> set:
    """Every string one edit away: a letter dropped, two neighbours swapped, one replaced, one added."""
    splits = [(w[:i], w[i:]) for i in range(len(w) + 1)]
    return ({a + b[1:] for a, b in splits if b}
            | {a + b[1] + b[0] + b[2:] for a, b in splits if len(b) > 1}
            | {a + c + b[1:] for a, b in splits if b for c in LETTERS}
            | {a + c + b for a, b in splits for c in LETTERS})


def near_misses(word: str, n: int = 5) -> list:
    """Real words within two edits of `word`, closest first, then most common (Norvig's spelling-corrector
    method; ~30 ms). Candidates for the "did they mean…?" judge, never a correction on their own: measured
    2026-12-08, the top one is right 83% of the time, the right word is in the top 5 94% (n=241)."""
    w = word.strip().lower()
    if not (w.isascii() and w.isalpha()):
        return []
    vocab, one = _vocabulary(), _edits(w)
    near = {x for x in one if x in vocab and x != w}
    far = {y for x in one for y in _edits(x) if y in vocab and y != w} - near
    ranked = sorted([(1, x) for x in near] + [(2, x) for x in far], key=lambda p: (p[0], -zipf_frequency(p[1], "en"), p[1]))
    out = []
    for _, x in ranked:  # a suggestion that is itself a known misspelling (accomodate) becomes its correct word
        found = lookup(x) if len(out) < n else None
        x = found["headword"] if found and found["corrects"] and found["headword"].isalpha() else x
        if x != w and x not in out:
            out.append(x)
        if len(out) == n:
            break
    return out


# ---- cards ---------------------------------------------------------------------------

def _ask(system: str, user: str, env: dict, purpose: str = "card") -> tuple:
    """One model call on the production chain → (parsed JSON or None, the call log rows)."""
    import generate as G
    calls = []  # this call's own row, never a slice of the shared log (other threads write to it too)
    try:
        raw, _ = G.call_model(system, user, env, purpose=purpose)
        calls.append(G.last_call())
        parsed = json.loads(re.sub(r"^```(json)?\s*|\s*```$", "", raw.strip(), flags=re.M).strip())
    except Exception as exc:  # the capture still succeeds; backfill fills the gap later
        print(f"[card] model call failed ({exc})")
        parsed = None
    return parsed, calls


def _jev_spelling(word: str, candidates: list) -> tuple:
    """Jev's pick among the candidates → ((answer, probability) | None, call rows). None when it failed."""
    from . import typesafe
    try:
        q = typesafe.spelling_question(candidates)
        out = typesafe.ask({"typed": word, "candidates": candidates}, {"meant": q})
        a = out["answers"]["meant"]
        sha = hashlib.sha1(json.dumps(q, sort_keys=True).encode()).hexdigest()[:12]
        row = ("spelling-jev", out["model"] or typesafe.MODEL, out["tokens_in"], 0, out["ms"],
               typesafe.cost(out["tokens_in"]), None, json.dumps(a["probabilities"]), sha)
        return (a["choice"], a["probabilities"][a["choice"]]), [row]
    except Exception as exc:  # without Jev nothing is corrected; Gemma's real/unknown still stands
        print(f"[spelling] Jev failed ({exc})")
        return None, []


def judge_spelling(word: str, env: dict) -> tuple:
    """D96, for a word Wiktionary doesn't have: did they mean a real word spelled like it? Gemma and Jev get the
    same up-to-five dictionary words at the same time (the wait is Gemma's; Jev is faster). → (answer, call rows):
    a dictionary word (both picked it, Jev ≥ JEV_SURE), "real" (Gemma: a word in its own right), or "unknown"."""
    from concurrent.futures import ThreadPoolExecutor
    candidates = near_misses(word)
    with ThreadPoolExecutor(1) as pool:
        jev = pool.submit(_jev_spelling, word, candidates) if candidates else None  # no options: Jev can't change it
        parsed, calls = _ask(SPELLING_SYSTEM, spelling_message(word, candidates), env, purpose="spelling")
        pick, jev_calls = jev.result() if jev else (None, [])
    gemma = str((parsed or {}).get("answer", "")).strip().lower()
    if gemma in ("real", "unknown"):
        return gemma, calls + jev_calls
    agreed = gemma in candidates and pick is not None and pick[0] == gemma and pick[1] >= JEV_SURE
    return (gemma if agreed else "unknown"), calls + jev_calls


def write_examples(con, lexicon_id: int, headword: str, env: dict) -> list:
    """Model examples for the first MAX_EXAMPLE_SENSES meanings still missing them. Returns call rows."""
    rows = con.execute("SELECT id, pos, gloss, examples FROM senses WHERE lexicon_id=? ORDER BY ord",
                       (lexicon_id,)).fetchall()[:MAX_EXAMPLE_SENSES]
    todo = [r for r in rows if r["examples"] is None]
    if not todo:
        return []
    meanings = "\n".join(f"{i}. ({r['pos']}) {r['gloss']}" for i, r in enumerate(todo, 1))
    parsed, calls = _ask(EXAMPLES_SYSTEM, f"WORD: {headword}\nMEANINGS:\n{meanings}", env)
    got = (parsed or {}).get("examples") or {}
    for i, r in enumerate(todo, 1):
        ex = got.get(str(i))
        if isinstance(ex, list) and ex:
            con.execute("UPDATE senses SET examples=? WHERE id=?", (json.dumps([str(x) for x in ex[:3]]), r["id"]))
    con.commit()
    return calls


def _insert_lexicon(con, headword: str, source: str, ipa: list, url: str | None, dump: str | None,
                    senses: list) -> int:
    """Create the shared card (with its rarity, D61); if another request created it first, use theirs."""
    from . import rarity
    cur = con.execute("INSERT OR IGNORE INTO lexicon (headword, source, ipa, source_url, dump, created_at, zipf) "
                      "VALUES (?,?,?,?,?,?,?)", (headword, source, json.dumps(ipa), url, dump, db.now(),
                                                 rarity.zipf(headword)))
    lid = con.execute("SELECT id FROM lexicon WHERE headword=?", (headword,)).fetchone()[0]
    if cur.rowcount:
        con.executemany("INSERT INTO senses (lexicon_id, ord, pos, gloss, tags, examples, synonyms) "
                        "VALUES (?,?,?,?,?,?,?)",
                        [(lid, i, s["pos"], s["gloss"], json.dumps(s.get("tags", [])),
                          json.dumps(s["examples"]) if s.get("examples") else None,
                          json.dumps(s["synonyms"]) if "synonyms" in s else None)
                         for i, s in enumerate(senses, 1)])
    con.commit()
    return lid


def inflections(word: str) -> list:
    """Spellings Wiktionary lists as inflections of `word` (bolster → bolstered, bolstering, bolsters):
    English suffix rules propose them, the reference file confirms them. A form with meanings of its
    own still counts (real Wiktionary has "bolstered" as an adjective too). For rarity (D61)."""
    w = word.lower()
    if not DICT_PATH.exists() or " " in w:
        return []
    stems = {w}
    if w.endswith("e"):
        stems.add(w[:-1])                                        # stoke → stoking
    if len(w) > 2 and w.endswith("y") and w[-2] not in "aeiou":
        stems.add(w[:-1] + "i")                                  # exigency → exigencies
    if len(w) > 2 and w[-1] not in "aeiouwxy" and w[-2] in "aeiou" and w[-3] not in "aeiou":
        stems.add(w + w[-1])                                     # stop → stopped
    cands = sorted({s + suffix for s in stems for suffix in ("s", "es", "d", "ed", "ing", "er", "est")} - {w})
    con = sqlite3.connect(f"file:{DICT_PATH}?mode=ro", uri=True)
    try:
        rows = con.execute(f"SELECT word, data FROM entries WHERE word IN ({','.join('?' * len(cands))})", cands)
        return sorted({c for c, data in rows
                       if any(w in [f.lower() for f in s.get("form_of", [])] for s in json.loads(data)["senses"])})
    finally:
        con.close()


def lemma(word: str) -> str:
    """The dictionary form a saved word is stored as (D58): inflections fold into their lemma
    (bolstered → bolster, mice → mouse); spelling variants and words with meanings of their own
    stay as typed (belabor, protracted)."""
    found = lookup(word)
    return found["lemma"] if found else word


def build_card(con, word: str, env: dict, examples: bool = True) -> tuple:
    """The capture flow (diagram): Wiktionary (corrected if it calls the spelling a misspelling) → shared
    list → the spelling check for a word it lacks (D96) → model card or unverified.
    Returns (word to save, lexicon_id | None, first definition | "", call rows): the word to save differs from
    `word` when it was corrected (unincumbered → unencumbered, aucpicious → auspicious).
    examples=False: a Wiktionary card is saved without its examples, for the caller to write after
    replying (save first, write later: the save doesn't wait 1–2 s on the model)."""
    found, calls = lookup(word), []
    if found and found["corrects"]:
        word = found["headword"]
    if not found and not con.execute("SELECT 1 FROM lexicon WHERE headword=?", (word,)).fetchone():
        answer, calls = judge_spelling(word, env)
        if answer == "unknown":
            return word, None, "", calls   # unverified: stays in the user's own list only
        if answer != "real":
            found = lookup(answer)          # a candidate is always a dictionary word
            if not found:
                return word, None, "", calls
            word = found["lemma"]           # sycophants → sycophant
    headword = found["headword"] if found else word
    row = con.execute("SELECT id FROM lexicon WHERE headword=?", (headword,)).fetchone()
    if row:  # someone already added it: no card model call
        return word, row["id"], first_gloss(con, row["id"]), calls
    if found:
        lid = _insert_lexicon(con, headword, "wiktionary", found["ipa"], found["source_url"], found["dump"],
                              found["senses"])
        return word, lid, first_gloss(con, lid), calls + (write_examples(con, lid, headword, env) if examples else [])
    parsed, more = _ask(UNKNOWN_SYSTEM, f"WORD: {word}", env)
    calls += more
    if not parsed or not parsed.get("real") or not parsed.get("definition"):
        return word, None, "", calls
    lid = _insert_lexicon(con, word, "model", [], None, None,
                          [{"pos": parsed.get("pos"), "gloss": parsed["definition"],
                            "examples": [str(x) for x in parsed.get("examples", [])][:3]}])
    return word, lid, parsed["definition"], calls


def search(q: str, limit: int = 6) -> list:
    """D94: dictionary words for the Words tab's search, so a word can be looked up before it's retained.
    The typed word itself first (its lemma when it's an inflection: bolstered → bolster), then words that start
    with it, most common first (wordfreq); names, places and inflections are left out (only real headwords
    with meanings `lookup` keeps). Each: headword, first meaning's part of speech and gloss, rarity. No model."""
    from wordfreq import zipf_frequency
    from . import rarity
    q = q.strip().lower()
    if len(q) < 2 or not DICT_PATH.exists():
        return []
    con = sqlite3.connect(f"file:{DICT_PATH}?mode=ro", uri=True)
    try:   # index range scan: every entry spelled with this prefix (lowercase: names are capitalised)
        cands = [r[0] for r in con.execute("SELECT DISTINCT word FROM entries WHERE word >= ? AND word < ? LIMIT 50000",
                                           (q, q + "\uffff"))
                 if (" " in q or " " not in r[0]) and ("-" in q or "-" not in r[0])]   # no compounds unless typed
    finally:
        con.close()
    ranked = sorted(cands, key=lambda w: (w != q, -zipf_frequency(w, "en"), len(w)))
    out, seen = [], set()
    for w in ranked[:40]:   # bounded: each candidate is a lookup
        found = lookup(w)
        if not found or found["headword"] in seen or (w != q and (found["headword"] != w or found["points_to"])):
            continue   # not a word we'd card, already listed, or a form of another word (churning, submitting)
        h = found["headword"]
        seen.add(h)
        z = rarity.zipf(h)
        out.append({"headword": h, "pos": found["senses"][0]["pos"], "gloss": found["senses"][0]["gloss"],
                    "rarity": {"zipf": z, "band": rarity.band(z)}})
        if len(out) == limit:
            break
    return out


def look_up(con, word: str) -> tuple | None:
    """A word's card without saving it (D92: a synonym tapped on a card) → (card, lexicon_id | None), or None
    when the reference file doesn't have it. The shared card when one exists (with its examples); otherwise
    Wiktionary's meanings and the rarity, read on the spot: no model call, nothing written."""
    from . import rarity
    found = lookup(word)
    if not found:
        return None
    row = con.execute("SELECT id FROM lexicon WHERE headword=?", (found["headword"],)).fetchone()
    if row:
        return cards(con, {row["id"]})[row["id"]], row["id"]
    z = rarity.zipf(found["headword"])
    return {"headword": found["headword"], "source": "wiktionary", "ipa": found["ipa"], "source_url": found["source_url"],
            "senses": [{"pos": s["pos"], "gloss": s["gloss"], "tags": s.get("tags", []), "examples": [],
                        "synonyms": s["synonyms"][:MAX_SYNONYMS]} for s in found["senses"]],
            "rarity": {"zipf": z, "band": rarity.band(z)}}, None


def share_card(con, word: str, env: dict) -> tuple | None:
    """D92 (option A): the shared card with its model examples, written now so a tapped synonym shows one
    and a later save reuses it free → (lexicon_id, call rows), or None when Wiktionary doesn't have the
    word (no model-written card for a word nobody saved)."""
    found = lookup(word)
    if not found:
        return None
    row = con.execute("SELECT id FROM lexicon WHERE headword=?", (found["headword"],)).fetchone()
    lid = row["id"] if row else _insert_lexicon(con, found["headword"], "wiktionary", found["ipa"],
                                                 found["source_url"], found["dump"], found["senses"])
    return lid, write_examples(con, lid, found["headword"], env)   # [] when every meaning has its examples


def first_gloss(con, lexicon_id: int) -> str:
    r = con.execute("SELECT gloss FROM senses WHERE lexicon_id=? ORDER BY ord LIMIT 1", (lexicon_id,)).fetchone()
    return r[0] if r else ""


def cards(con, lexicon_ids: set) -> dict:
    """{lexicon_id: card} for the API, in two queries."""
    from . import anatomy, rarity
    ids = [i for i in lexicon_ids if i]
    if not ids:
        return {}
    marks = ",".join("?" * len(ids))
    out = {r["id"]: {"headword": r["headword"], "source": r["source"], "ipa": json.loads(r["ipa"] or "[]"),
                     "source_url": r["source_url"], "senses": [], "anatomy": anatomy.for_card(r["anatomy"]),
                     "rarity": {"zipf": r["zipf"], "band": rarity.band(r["zipf"])} if r["zipf"] is not None else None}
           for r in con.execute(f"SELECT * FROM lexicon WHERE id IN ({marks})", ids)}
    for s in con.execute(f"SELECT * FROM senses WHERE lexicon_id IN ({marks}) ORDER BY lexicon_id, ord", ids):
        out[s["lexicon_id"]]["senses"].append({"pos": s["pos"], "gloss": s["gloss"],
                                               "tags": json.loads(s["tags"] or "[]"),
                                               "examples": json.loads(s["examples"] or "[]"),
                                               "synonyms": json.loads(s["synonyms"] or "[]")[:MAX_SYNONYMS]})
    return out


def backfill_synonyms(con) -> int:
    """Synonyms for Wiktionary cards from before D89, matched to their meanings by gloss (a lookup, no
    model). Waits for a reference file built with synonyms, so an old one can't fill everything with [].
    Idempotent; returns the number of cards filled."""
    if not DICT_PATH.exists():
        return 0
    ref = sqlite3.connect(f"file:{DICT_PATH}?mode=ro", uri=True)
    try:
        if not ref.execute("SELECT 1 FROM meta WHERE key='synonyms'").fetchone():
            return 0
    finally:
        ref.close()
    rows = con.execute("SELECT DISTINCT l.id, l.headword FROM lexicon l JOIN senses s ON s.lexicon_id = l.id "
                       "WHERE l.source='wiktionary' AND s.synonyms IS NULL").fetchall()
    for r in rows:
        by_gloss = {s["gloss"]: s["synonyms"] for s in (lookup(r["headword"]) or {}).get("senses", [])}
        for s in con.execute("SELECT id, gloss FROM senses WHERE lexicon_id=? AND synonyms IS NULL", (r["id"],)).fetchall():
            con.execute("UPDATE senses SET synonyms=? WHERE id=?", (json.dumps(by_gloss.get(s["gloss"], [])), s["id"]))
    con.commit()
    return len(rows)


def backfill() -> None:
    """Cards for every word row without one (definitions become the card's first meaning,
    as for new words), then examples wherever the model hasn't written them yet."""
    from . import engine
    env = engine.model_env()
    con = db.connect()
    cost = 0.0
    words = sorted({r["word"] for r in con.execute("SELECT word FROM words WHERE lexicon_id IS NULL")})
    print(f"[backfill] {len(words)} words without a card")
    for i, w in enumerate(words, 1):
        saved, lid, definition, calls = build_card(con, w, env)
        cost += db.record_calls(con, None, None, calls, engine.PRICES, day=db.server_day())
        if lid and saved != w:   # a correction renames the user's word: not a backfill's call to make
            print(f"[backfill] {w}: looks like {saved}; left as is")
        elif lid:
            con.execute("UPDATE words SET lexicon_id=?, definition=? WHERE word=? AND lexicon_id IS NULL",
                        (lid, definition, w))
            con.commit()
        print(f"[backfill] {i}/{len(words)} {w}: {'card ' + str(lid) if lid else 'not found (kept as is)'}")
    for r in con.execute("SELECT DISTINCT l.id, l.headword FROM lexicon l JOIN senses s ON s.lexicon_id = l.id "
                         "WHERE s.examples IS NULL AND l.source='wiktionary'").fetchall():
        cost += db.record_calls(con, None, None, write_examples(con, r["id"], r["headword"], env), engine.PRICES, day=db.server_day())
    print(f"[backfill] done, ${cost:.4f}")
    con.close()


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "build":
        build(pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else sorted(DICT_DIR.glob("*.jsonl"))[-1])
    elif cmd == "backfill":
        db.init()
        backfill()
    else:
        print(__doc__)
