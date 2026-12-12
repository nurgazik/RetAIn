"""Discover words: the swipe deck's pool (PRD D97; diagram flow-discover-words).

The pool is built by code, never by a model (so D55 needs no eval): single English words that are both in the
local Wiktionary (D48) and in wordfreq, whose word-family Zipf (D61, the score the card shows) is 2–4, the
Uncommon and Occasional bands (D90). A word is kept only when `dictionary.lookup` would card it as itself, so names,
inflections and spelling variants are already out (the D94 rules), and when its meanings aren't offensive, slang
or regional. Rebuilt by hand when the Wiktionary download is refreshed:

    .venv/bin/python -m src.service.discover build [out.json]
    .venv/bin/python -m src.service.discover origins data/discover/labels-….json data/discover/origins-….json
    .venv/bin/python -m src.service.discover mix <user_id>      (the taste vs horizon trial: retain rate per source)

The deck deals community words first, then taste cards (pool words like the reader's own, by BGE vectors) alternating
with horizon cards (any theme, at the reader's level): MIX below.
"""
import json
import os
import pathlib
import random
import re
import sqlite3
import sys
from collections import Counter
from datetime import datetime, timedelta, timezone
from functools import lru_cache

import numpy as np
from wordfreq import get_frequency_dict, zipf_frequency

from . import db, dictionary, embed, rarity
from .config import DISCOVER_ORIGINS, DISCOVER_VECTORS

LOW, HIGH = 2.0, 4.0                       # Zipf: uncommon + occasional (D90)
POS = {"noun", "verb", "adj", "adv"}      # parts of speech a reader collects
# Any meaning with one of these tags, and the word is out: not something to suggest to a stranger.
OFFENSIVE = {"offensive", "vulgar", "derogatory", "slur", "ethnic", "pejorative"}
# The first (main) meaning with one of these, and the word is out: a learner meets the word in that sense.
NARROW = {"slang", "dialectal", "regional", "archaic", "obsolete", "dated", "rare", "nonstandard",
          "abbreviation", "initialism", "acronym", "Internet"}


def _candidates() -> list:
    """Lowercase ASCII words wordfreq knows, near the band (the family score is checked later, per word)."""
    vocab = dictionary._vocabulary()
    return sorted(w for w in get_frequency_dict("en", "large")
                  if w in vocab and len(w) >= 4 and LOW - 0.5 <= zipf_frequency(w, "en") < HIGH + 0.2)


def _inflection_of(con, word: str) -> list:
    """The words Wiktionary says `word` is an inflection of (briefed → brief), even when it has meanings of its own."""
    return sorted({f.lower() for (data,) in con.execute("SELECT data FROM entries WHERE word=?", (word,))
                   for s in json.loads(data)["senses"] for f in s.get("form_of", [])} - {word})


def entry(word: str, con=None) -> dict | None:
    """The pool row for `word`, or None when the deck shouldn't show it."""
    found = dictionary.lookup(word)
    if not found or found["headword"] != word or found["points_to"]:
        return None
    # An inflection the card keeps for its own meanings (briefed, swept) is still the base word's form: the deck shows
    # the base. Unless the form is the more common word (intoxicating 2.97 vs intoxicate 1.94: people meet the form).
    if con is not None and any(zipf_frequency(b, "en") >= zipf_frequency(word, "en") for b in _inflection_of(con, word)):
        return None
    senses = found["senses"]
    if senses[0]["pos"] not in POS or NARROW & set(senses[0]["tags"]):
        return None
    if any(OFFENSIVE & set(s["tags"]) for s in senses):
        return None
    z = rarity.zipf(word)
    if not LOW <= z < HIGH:
        return None
    return {"word": word, "zipf": z, "band": rarity.band(z), "pos": senses[0]["pos"], "gloss": senses[0]["gloss"]}


def build(out: pathlib.Path) -> list:
    cands = _candidates()
    print(f"[discover] {len(cands):,} candidates", file=sys.stderr)
    pool = []
    con = sqlite3.connect(f"file:{dictionary.DICT_PATH}?mode=ro", uri=True)
    for i, w in enumerate(cands, 1):
        row = entry(w, con)
        if row:
            pool.append(row)
        if i % 5000 == 0:
            print(f"[discover] {i:,}/{len(cands):,} checked, {len(pool):,} kept", file=sys.stderr)
    out.write_text(json.dumps(pool, ensure_ascii=False, indent=0))
    return pool


def build_origins(labels: pathlib.Path, out: pathlib.Path) -> dict:
    """The Origin line's source (D97, on trial): Wiktionary's etymology for each kept word, from the English entry
    whose meanings include the one the deck shows (a word can have several etymologies: bluff, verge). Reads the
    full download in data/dictionary/ (~5 s); the reference file keeps no etymology (dictionary._trim)."""
    import re
    keep = {r["word"]: r for r in json.loads(labels.read_text())["words"] if r["verdict"] == "keep"}
    found = {}
    dump = sorted(dictionary.DICT_DIR.glob("*.jsonl"))[-1]
    with dump.open(encoding="utf-8") as f:
        for line in f:
            if '"etymology_text"' not in line or '"lang_code": "en"' not in line:
                continue
            m = re.search(r'"word": "([^"]+)"', line)
            if not m or m.group(1).lower() not in keep:
                continue
            e = json.loads(line)
            if e.get("lang_code") == "en" and e.get("etymology_text") and e["word"].lower() in keep:
                found.setdefault(e["word"].lower(), []).append(
                    ({(s.get("glosses") or [""])[-1] for s in e.get("senses", [])}, e["etymology_text"]))
    origins = {}
    for w, r in keep.items():
        ents = found.get(w, [])
        pick = next((et for gl, et in ents if r["gloss"] in gl), ents[0][1] if ents else None)
        if pick:
            origins[w] = pick
    out.write_text(json.dumps({"meta": {"dump": dump.name, "labels": labels.name,
                                        "licence": "Wiktionary, CC BY-SA 4.0"}, "origins": origins}, ensure_ascii=False))
    print(f"{len(origins):,} of {len(keep):,} kept words have an origin → {out}")
    return origins


def report(pool: list, n: int = 50, seed: int = 7) -> None:
    print(f"pool: {len(pool):,} words")
    for band, k in Counter(r["band"] for r in pool).most_common():
        print(f"  {band}: {k:,}")
    for pos, k in Counter(r["pos"] for r in pool).most_common():
        print(f"  {pos}: {k:,}")
    print(f"\n{n} random words (seed {seed}):")
    for r in sorted(random.Random(seed).sample(pool, min(n, len(pool))), key=lambda r: -r["zipf"]):
        print(f"  {r['word']:<18} {r['zipf']:.2f} {r['band']:<10} {r['pos']:<5} {r['gloss'][:70]}")


# ---- serving (D97): the stored pool, the deck's order, the reader's verdicts --------------------------------------

K = 5                      # community: a word shows as "Saved by N readers" once at least K other readers saved it
DEFAULT_LEVEL = 3.5        # a reader with no carded words starts in the Occasional band (D90)
KNOWN_STEP = 0.1           # each "I know it" among the last 20 verdicts moves the level this much rarer
NEAREST = 200              # horizon: pick from this many words nearest the reader's level, in a seeded shuffle
# The deck's mix after community words (founder 2026-12-12): taste cards play to what the reader already saves,
# horizon cards widen their range. The pattern repeats; 1:1 for the first ~100 swipes, then set from retain rates.
MIX = ("taste", "horizon")
TASTE_K = 3                # taste: a pool word's score is the mean of its K highest similarities to the reader's words
RARITY_WEIGHT = 0.5        # taste: how much closeness to the reader's level counts beside taste (the eval's setting)
TWIN = 0.75                # taste: a card this similar (cosine) to one already dealt is a near-twin, left for later;
                           # BGE: rebut~refute 0.88, breather~lull 0.79, abate~pacify 0.73; random pairs' 99th pct 0.64
EMBED_CAP = 50             # vectors fetched per request for the reader's words outside the pool (~$0.0000001 each)
VERDICTS = ("retained", "skipped", "known")
SKIP_BACK_DAYS = 30        # "Skip for now" (founder 2026-12-12): a skipped word may be dealt again after this many days
SKIP_RETIRE = 2            # ... until its second skip, which is final; Retain it and I know it are final at once
# Hand-excluded after the 2026-12-11 check: puto (a Spanish vulgarity; English Wiktionary only lists the rice cake),
# minx (its main sense demeans women), spook (also a racial slur). Kept out whatever a labelling says.
EXCLUDE = {"puto", "minx", "spook"}


def load_pool(con, path: pathlib.Path | None) -> int:
    """Copy the labelled pool's kept words into `discover_pool` (idempotent; nothing deleted: rows from an older
    build stay but are ignored, since serving reads only the newest build). Returns rows written, 0 when current."""
    if not path or not pathlib.Path(path).exists():
        return 0
    data = json.loads(pathlib.Path(path).read_text())
    built = data["meta"]["built"]
    have = con.execute("SELECT COUNT(*) FROM discover_pool WHERE built=?", (built,)).fetchone()[0]
    rows = [(r["word"], r["zipf"], r["meaning"], r["gloss"], built) for r in data["words"]
            if r["verdict"] == "keep" and r["word"] not in EXCLUDE]
    if have == len(rows):
        return 0
    con.executemany("INSERT INTO discover_pool (word, zipf, meaning, gloss, built) VALUES (?,?,?,?,?) "
                    "ON CONFLICT(word) DO UPDATE SET zipf=excluded.zipf, meaning=excluded.meaning, "
                    "gloss=excluded.gloss, built=excluded.built", rows)
    con.commit()
    return len(rows)


_CURRENT = "built = (SELECT MAX(built) FROM discover_pool)"


def _unseen(col: str = "word") -> str:
    """Not already the reader's word (any status: a deleted word stays gone) and not swiped before, except a word
    skipped once, SKIP_BACK_DAYS or more ago. Needs the parameters `_args` gives."""
    return (f"{col} NOT IN (SELECT word FROM words WHERE user_id=:u) "
            f"AND {col} NOT IN (SELECT word FROM discover_seen WHERE user_id=:u "
            f"AND NOT (verdict='skipped' AND skips < :retire AND at <= :back))")


def _args(uid: str, **more) -> dict:
    back = (datetime.now(timezone.utc) - timedelta(days=SKIP_BACK_DAYS)).isoformat(timespec="microseconds")
    return {"u": uid, "retire": SKIP_RETIRE, "back": back} | more


def _community(con, uid: str, n: int) -> list:
    rows = con.execute(f"SELECT p.*, COUNT(DISTINCT w.user_id) AS readers FROM discover_pool p "
                       f"JOIN words w ON w.word = p.word AND w.status != 'deleted' AND w.user_id != :u "
                       f"WHERE p.{_CURRENT} AND {_unseen('p.word')} "
                       f"GROUP BY p.word HAVING readers >= :k ORDER BY readers DESC, p.word LIMIT :n",
                       _args(uid, k=K, n=n)).fetchall()
    return [dict(r) | {"source": "community"} for r in rows]


@lru_cache(maxsize=1)
def _pool_vectors(path: str):
    """The pool's vectors (one row per word, model and word order in the .json beside the .npy), or None."""
    p = pathlib.Path(path)
    meta = p.with_suffix(".json")
    if not path or not p.exists() or not meta.exists():
        return None
    m = json.loads(meta.read_text())
    return np.load(p), {w: i for i, w in enumerate(m["words"])}, m["model"]


def _profile(con, uid: str, pool: np.ndarray, index: dict, model: str, day: str) -> tuple:
    """The reader's words and a vector for each: the pool's own for pool words, otherwise "word: first meaning" from
    the shared `word_vectors` cache, fetching up to EMBED_CAP missing ones (a failed fetch leaves them out this time).
    A fetch is logged in `calls` (purpose `discover-embed`, OpenRouter's billed cost) against the reader's day."""
    rows = con.execute("SELECT w.word, (SELECT s.gloss FROM senses s WHERE s.lexicon_id = w.lexicon_id ORDER BY s.ord "
                       "LIMIT 1) AS gloss FROM words w WHERE w.user_id=? AND w.status != 'deleted' ORDER BY w.id",
                       (uid,)).fetchall()
    texts = {r["word"]: embed.text(r["word"], r["gloss"]) if r["gloss"] else r["word"]
             for r in rows if r["word"] not in index}
    cached = {t: np.frombuffer(v, dtype=np.float32) for t, v in con.execute(
        f"SELECT text, vec FROM word_vectors WHERE model=? AND text IN ({','.join('?' * len(texts))})",
        (model, *texts.values()))} if texts else {}
    missing = [t for t in texts.values() if t not in cached][:EMBED_CAP]
    if missing:
        try:
            m, usage = embed.embed(missing, model, os.environ.get("OPENROUTER_API_KEY", ""))
            db.record_calls(con, uid, None, [("discover-embed", model, usage["tokens"], 0, usage["ms"], usage["usd"],
                                              None, None, None, usage["host"])], {}, day=day)
            con.executemany("INSERT OR REPLACE INTO word_vectors (model, text, vec) VALUES (?,?,?)",
                            [(model, t, v.tobytes()) for t, v in zip(missing, m)])
            con.commit()
            cached |= dict(zip(missing, m))
        except Exception as e:   # the deck still works: those words just don't shape this batch
            print(f"[discover] embedding {len(missing)} words failed: {e}")
    words, vecs = [], []
    for r in rows:
        v = pool[index[r["word"]]] if r["word"] in index else cached.get(texts[r["word"]])
        if v is not None:
            words.append(r["word"])
            vecs.append(v)
    return words, (np.stack(vecs) if vecs else np.zeros((0, pool.shape[1]), dtype=np.float32))


def _taste(con, uid: str, n: int, exclude: set, day: str) -> list:
    """Pool words most like the reader's own (the hidden-words test: data/evals/recommend-2026-12-11.json), at about
    their level. Never a run of near-twins: at most one card per word of theirs, and none within TWIN of a card in
    this batch or still on the phone."""
    pv = _pool_vectors(str(DISCOVER_VECTORS))
    if pv is None:
        return []
    pool, index, model = pv
    words, vecs = _profile(con, uid, pool, index, model, day)
    cands = [dict(r) for r in con.execute(f"SELECT * FROM discover_pool WHERE {_CURRENT} AND {_unseen()}", _args(uid))
             if r["word"] in index and r["word"] not in exclude]
    if not words or not cands:
        return []
    cm = pool[[index[r["word"]] for r in cands]]
    t = embed.taste(cm, vecs, TASTE_K)
    rar = -np.abs(np.array([r["zipf"] for r in cands], dtype=np.float32) - level(con, uid))
    score = (t - t.mean()) / (t.std() + 1e-9) + RARITY_WEIGHT * rar / (rar.std() + 1e-9)
    out, used = [], set()
    dealt = [pool[index[w]] for w in exclude if w in index]
    for i in np.argsort(-score, kind="stable"):
        near = words[int(np.argmax(vecs @ cm[i]))]
        if near in used or any(float(d @ cm[i]) >= TWIN for d in dealt):
            continue
        used.add(near)
        dealt.append(cm[i])
        out.append(cands[i] | {"source": "taste", "because": near})
        if len(out) == n:
            break
    return out


def level(con, uid: str) -> float:
    """The reader's level: the median rarity of their carded words, moved rarer by recent "I know it"s."""
    zs = sorted(r[0] for r in con.execute("SELECT l.zipf FROM words w JOIN lexicon l ON l.id = w.lexicon_id "
                                          "WHERE w.user_id=? AND w.status != 'deleted' AND l.zipf IS NOT NULL", (uid,)))
    base = zs[len(zs) // 2] if zs else DEFAULT_LEVEL
    known = con.execute("SELECT COUNT(*) FROM (SELECT verdict FROM discover_seen WHERE user_id=? "
                        "ORDER BY at DESC LIMIT 20) WHERE verdict='known'", (uid,)).fetchone()[0]
    return min(max(base - KNOWN_STEP * known, LOW), HIGH - 0.01)


def _horizon(con, uid: str, n: int, exclude: set) -> list:
    """Words at the reader's level, whatever their theme: a seeded shuffle of the NEAREST by rarity."""
    target = level(con, uid)
    near = [dict(r) for r in con.execute(f"SELECT * FROM discover_pool WHERE {_CURRENT} AND {_unseen()} "
                                         f"ORDER BY ABS(zipf - :t), word LIMIT :m", _args(uid, t=target, m=NEAREST))
            if r["word"] not in exclude]
    seen = con.execute("SELECT COUNT(*) FROM discover_seen WHERE user_id=?", (uid,)).fetchone()[0]
    random.Random(f"{uid}:{seen}").shuffle(near)   # varied but repeatable: the same state gives the same cards
    return [r | {"source": "horizon"} for r in near[:n]]


def next_cards(con, uid: str, n: int = 5, exclude=(), day: str = "") -> list:
    """The deck's next words: community words first, then taste and horizon cards in the MIX pattern; when one runs
    out the other fills. `exclude`: words the phone already holds, not yet swiped. `day`: the reader's day, for the
    cost log of any embedding call."""
    exclude = set(exclude)
    out = [r for r in _community(con, uid, n + len(exclude)) if r["word"] not in exclude][:n]
    have = {r["word"] for r in out}
    sources = {"taste": iter(_taste(con, uid, n, exclude | have, day)), "horizon": iter(_horizon(con, uid, n, exclude | have))}
    i = misses = 0
    while len(out) < n and misses < len(MIX):
        r = next((r for r in sources[MIX[i % len(MIX)]] if r["word"] not in have), None)
        i += 1
        if r is None:
            misses += 1
            continue
        misses = 0
        have.add(r["word"])
        out.append(r)
    return out


ORIGIN_MAX = 160


@lru_cache(maxsize=1)
def _origins(path: str) -> dict:
    p = pathlib.Path(path)
    return json.loads(p.read_text())["origins"] if path and p.exists() else {}


def short_origin(text: str) -> str:
    """The card's Origin line: the etymology's first sentence, cut at a comma before ORIGIN_MAX characters."""
    first = re.split(r"(?<=\.)\s", text.strip(), maxsplit=1)[0]
    if len(first) <= ORIGIN_MAX:
        return first
    cut = first[:ORIGIN_MAX]
    return cut[: cut.rfind(",")] + "…" if "," in cut else cut.rsplit(" ", 1)[0] + "…"


def card_for(con, row: dict) -> dict:
    """A deck card: the word's card as a lookup shows it (no model call), the meaning to show (0-based `sense`, the
    labeller's choice, D97) and why it's here."""
    found = dictionary.look_up(con, row["word"])
    card = found[0] if found else None
    sense = min(row["meaning"], len(card["senses"])) - 1 if card else 0
    return {"word": row["word"], "gloss": row["gloss"], "sense": sense, "zipf": row["zipf"], "band": rarity.band(row["zipf"]),
            "source": row["source"], "readers": row.get("readers"), "because": row.get("because"), "card": card,
            "origin": (lambda t: short_origin(t) if t else None)(_origins(str(DISCOVER_ORIGINS)).get(row["word"]))}


def record(con, uid: str, word: str, verdict: str, source: str | None, day: str, at: str) -> None:
    """The latest verdict on a word (and the source that dealt it), counting its skips."""
    con.execute("INSERT INTO discover_seen (user_id, word, verdict, source, at, day, skips) VALUES (?,?,?,?,?,?,?) "
                "ON CONFLICT(user_id, word) DO UPDATE SET verdict=excluded.verdict, source=excluded.source, "
                "at=excluded.at, day=excluded.day, skips=discover_seen.skips + excluded.skips",
                (uid, word, verdict, source, at, day, int(verdict == "skipped")))


def in_pool(con, word: str) -> bool:
    return con.execute(f"SELECT 1 FROM discover_pool WHERE word=? AND {_CURRENT}", (word,)).fetchone() is not None


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "build":
        path = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path("discover_pool.json")
        report(build(path))
    elif cmd == "mix":       # mix <user_id>: the taste vs horizon trial, how often each kind of card was retained
        from . import db
        con = db.connect()
        print(f"{'source':<10} {'cards':>5} {'retained':>9} {'skipped':>8} {'known':>6}")
        for r in con.execute("SELECT source, COUNT(*) n, SUM(verdict='retained') r, SUM(verdict='skipped') s, "
                             "SUM(verdict='known') k FROM discover_seen WHERE user_id=? GROUP BY source ORDER BY n DESC",
                             (sys.argv[2],)):
            print(f"{r['source'] or '?':<10} {r['n']:>5} {r['r']:>4} ({r['r'] / r['n']:>3.0%}) {r['s']:>8} {r['k']:>6}")
    elif cmd == "origins":   # origins <labels.json> <out.json>
        build_origins(pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3]))
    else:
        print(__doc__)
