"""Wiktionary synonyms spike (2026-12-06): could word cards show synonyms from the dictionary we
already use (D48)? Our reference file drops them (dictionary._trim), so this reads the raw dump.

For every shared card in data/service.db (read-only) it measures:
  - cards and kept meanings with synonyms Wiktionary ties to that meaning (sense-level),
  - cards with only word-level synonyms (not tied to a meaning),
  - what's left after dropping archaic/obsolete/rare/dated synonyms and "Thesaurus:" links,
  - what's left when only synonyms MORE common than the card's word count (wordfreq Zipf;
    research: a synonym the reader already knows helps, two new near-synonyms interfere).
Meanings are matched to the dump by gloss text (cards store Wiktionary's last gloss verbatim).
Synonym Zipf is the single word's (no inflection family; multi-word synonyms use wordfreq's
phrase estimate) — a spike shortcut, not rarity.py's rule.

Caches matched entries to output/synonym_entries.json so reruns skip the 3 GB scan.
Writes output/wiktionary_synonyms.json (numbers + per-card detail).
Run: .venv/bin/python spikes/wiktionary_synonyms.py <dump.jsonl>"""
import json
import pathlib
import sqlite3
import sys
from collections import defaultdict

from wordfreq import zipf_frequency

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "output"
CACHE = OUT / "synonym_entries.json"
DROP = {"archaic", "obsolete", "rare", "dated"}


def cards() -> list:
    con = sqlite3.connect(f"file:{ROOT / 'data' / 'service.db'}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    out = {r["id"]: {"headword": r["headword"], "zipf": r["zipf"], "senses": []}
           for r in con.execute("SELECT id, headword, zipf FROM lexicon")}
    for s in con.execute("SELECT lexicon_id, ord, pos, gloss FROM senses ORDER BY lexicon_id, ord"):
        out[s["lexicon_id"]]["senses"].append({"ord": s["ord"], "pos": s["pos"], "gloss": s["gloss"]})
    return list(out.values())


def scan(dump: pathlib.Path, wanted: set) -> dict:
    found = defaultdict(list)
    with dump.open(encoding="utf-8") as f:
        for i, line in enumerate(f):
            if i % 500_000 == 0:
                print(f"  scanned {i:,} entries", file=sys.stderr)
            e = json.loads(line)
            key = e.get("word", "").lower()
            if key in wanted and e.get("lang_code") == "en" and e.get("pos") != "name":
                found[key].append({"pos": e.get("pos"), "synonyms": e.get("synonyms", []),
                                   "senses": [{"glosses": s.get("glosses"), "synonyms": s.get("synonyms", [])}
                                              for s in e.get("senses", [])]})
    return dict(found)


def clean(links: list) -> list:
    """Synonym words a learner could use: no Thesaurus pointers, no archaic/obsolete/rare/dated."""
    words = []
    for x in links:
        w = (x.get("word") or "").strip()
        if not w or w.startswith("Thesaurus:") or DROP & set(x.get("tags", [])):
            continue
        if w.lower() not in [v.lower() for v in words]:
            words.append(w)
    return words


def main() -> None:
    cs = cards()
    wanted = {c["headword"].lower() for c in cs}
    if CACHE.exists():
        entries = json.loads(CACHE.read_text())
    else:
        entries = scan(pathlib.Path(sys.argv[1]), wanted)
        OUT.mkdir(exist_ok=True)
        CACHE.write_text(json.dumps(entries))

    n_senses = sum(len(c["senses"]) for c in cs)
    t = defaultdict(int)
    detail = []
    for c in cs:
        es = entries.get(c["headword"].lower(), [])
        by_gloss = {}
        for e in es:
            for s in e["senses"]:
                if s.get("glosses"):
                    by_gloss.setdefault(s["glosses"][-1], []).extend(s["synonyms"])
        raw_word_level = [x for e in es for x in e["synonyms"]]
        word_level = clean(raw_word_level)
        card = {"headword": c["headword"], "zipf": c["zipf"], "senses": [], "word_level": word_level}
        any_raw = any_clean = any_common = first_common = False
        for s in c["senses"]:
            if s["gloss"] in by_gloss:
                t["senses_matched"] += 1
            raw = by_gloss.get(s["gloss"], [])
            syn = clean(raw)
            common = [w for w in syn if zipf_frequency(w, "en") > (c["zipf"] or 0)]
            t["senses_raw"] += bool(raw)
            t["senses_clean"] += bool(syn)
            t["senses_common"] += bool(common)
            t["syn_clean_total"] += len(syn)
            t["syn_common_total"] += len(common)
            t["syn_multiword"] += sum(" " in w for w in syn)
            any_raw |= bool(raw); any_clean |= bool(syn); any_common |= bool(common)
            if s["ord"] == 1:
                first_common = bool(common)
                t["first_clean"] += bool(syn)
            card["senses"].append({"ord": s["ord"], "pos": s["pos"], "gloss": s["gloss"],
                                   "synonyms": syn, "more_common": common})
        wl_common = [w for w in word_level if zipf_frequency(w, "en") > (c["zipf"] or 0)]
        t["cards_sense_raw"] += any_raw
        t["cards_sense_clean"] += any_clean
        t["cards_sense_common"] += any_common
        t["cards_first_common"] += first_common
        t["cards_word_level_clean"] += bool(word_level)
        t["cards_word_level_only"] += bool(word_level) and not any_clean
        t["cards_any_clean"] += any_clean or bool(word_level)
        t["cards_any_common"] += any_common or bool(wl_common)
        t["cards_none"] += not (any_raw or raw_word_level)
        t["cards_not_in_dump"] += not es
        detail.append(card)

    n = len(cs)
    pct = lambda k, d: f"{t[k]} / {d} ({100 * t[k] / d:.0f}%)"
    print(f"\nCards: {n}   kept meanings: {n_senses}   (cards missing from this dump: {t['cards_not_in_dump']})")
    print(f"Meanings matched to the dump by gloss: {pct('senses_matched', n_senses)}")
    print("\nPER CARD")
    print(f"  any synonym, meaning-tied or word-level (cleaned): {pct('cards_any_clean', n)}")
    print(f"  meaning-tied synonyms, raw:                        {pct('cards_sense_raw', n)}")
    print(f"  meaning-tied synonyms, cleaned:                    {pct('cards_sense_clean', n)}")
    print(f"  meaning-tied, at least one MORE common than word:  {pct('cards_sense_common', n)}")
    print(f"  ... on the FIRST meaning:                          {pct('cards_first_common', n)}")
    print(f"  word-level synonyms only (not tied to a meaning):  {pct('cards_word_level_only', n)}")
    print(f"  any more-common synonym (meaning-tied or word):    {pct('cards_any_common', n)}")
    print(f"  no synonyms at all in Wiktionary:                  {pct('cards_none', n)}")
    print("\nPER MEANING")
    print(f"  with synonyms, raw:       {pct('senses_raw', n_senses)}")
    print(f"  with synonyms, cleaned:   {pct('senses_clean', n_senses)}")
    print(f"  with a more-common one:   {pct('senses_common', n_senses)}")
    print(f"  first meaning, cleaned:   {pct('first_clean', n)}")
    print(f"  synonyms per meaning that has any (cleaned): "
          f"{t['syn_clean_total'] / max(t['senses_clean'], 1):.1f}; multi-word share "
          f"{100 * t['syn_multiword'] / max(t['syn_clean_total'], 1):.0f}%")

    (OUT / "wiktionary_synonyms.json").write_text(json.dumps({"totals": t, "cards": detail}, indent=1))
    print(f"\nwrote {OUT / 'wiktionary_synonyms.json'}")


if __name__ == "__main__":
    main()
