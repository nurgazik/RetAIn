"""Discover words: the swipe deck's pool (PRD D97; diagram flow-discover-words).

The pool is built by code, never by a model (so D55 needs no eval): single English words that are both in the
local Wiktionary (D48) and in wordfreq, whose word-family Zipf (D61, the score the card shows) is 2–4, the
Uncommon and Occasional bands (D90). A word is kept only when `dictionary.lookup` would card it as itself, so names,
inflections and spelling variants are already out (the D94 rules), and when its meanings aren't offensive, slang
or regional. Rebuilt by hand when the Wiktionary download is refreshed:

    .venv/bin/python -m src.service.discover build [out.json]
"""
import json
import pathlib
import random
import sqlite3
import sys
from collections import Counter

from wordfreq import get_frequency_dict, zipf_frequency

from . import dictionary, rarity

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


def report(pool: list, n: int = 50, seed: int = 7) -> None:
    print(f"pool: {len(pool):,} words")
    for band, k in Counter(r["band"] for r in pool).most_common():
        print(f"  {band}: {k:,}")
    for pos, k in Counter(r["pos"] for r in pool).most_common():
        print(f"  {pos}: {k:,}")
    print(f"\n{n} random words (seed {seed}):")
    for r in sorted(random.Random(seed).sample(pool, min(n, len(pool))), key=lambda r: -r["zipf"]):
        print(f"  {r['word']:<18} {r['zipf']:.2f} {r['band']:<10} {r['pos']:<5} {r['gloss'][:70]}")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "build":
        path = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else pathlib.Path("discover_pool.json")
        report(build(path))
    else:
        print(__doc__)
