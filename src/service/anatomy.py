"""Word anatomy (UX-38, D103): how a word is built, shown on its card's headword.

Facts come from Etymikon (data/etymikon/, CC BY-SA 4.0; see its README): the parts an English word was made
from, or the Latin/Greek word it was borrowed from and that word's parts. A model (DeepSeek, D103;
prompts/anatomy.md) lines those parts up with the English spelling, glosses them and writes a literal line,
or answers none. Written once per headword after a save (like the examples), stored on lexicon.anatomy and
shared by every user. message() and parse() are shared with the eval (src/evals/anatomy.py).

  python -m service.anatomy backfill      anatomy for every saved word's card without one (idempotent)"""
import json
import re
import sys
import threading

import generate as G

from . import db
from .config import ROOT

ETY_DIR = ROOT / "data" / "etymikon"
PROMPT = (ROOT / "prompts" / "anatomy.md").read_text()
MODEL = {"model": "deepseek/deepseek-v4.1-flash", "call": G.make_openai_compat("https://openrouter.ai/api/v1"),
         "key": "OPENROUTER_API_KEY", "params": {"reasoning": {"enabled": False}}}  # fallback: G.FALLBACK
KINDS = ("prefix", "root", "suffix")
REASONS = ("misleads", "ending_only", "obscure", "unalignable")
GLOSS_CHARS = 90  # Etymikon glosses run long; the step needs the gist, not the whole entry

_facts, _lock = None, threading.Lock()


def _load() -> dict:
    """headword → facts, for the words Etymikon gives parts for. Read once (the 23 MB file), kept slim."""
    global _facts
    with _lock:
        if _facts is None:
            path = ETY_DIR / "words.json"
            if not path.exists():
                print(f"[anatomy] {path} missing: no word anatomy (see data/etymikon/README.md)")
                _facts = {}
                return _facts
            words = json.loads(path.read_text())["words"]
            roots = json.loads((ETY_DIR / "roots.json").read_text())["roots"]

            def part(p):
                if "r" in p:
                    r = roots.get(p["r"], {})
                    return {"form": p["f"], "key": p["r"], "kind": r.get("kind"),
                            "gloss": p.get("g") or r.get("gloss"), "lang": r.get("lang")}
                return {"form": p["f"], "word": p.get("w"), "kind": "word"}
            out = {}
            for w, e in words.items():
                if e.get("morphs"):
                    out[w] = {"source": "etymikon", "layer": "english", "parts": [part(m) for m in e["morphs"]]}
                elif (e.get("org") or {}).get("parts"):
                    o = e["org"]
                    out[w] = {"source": "etymikon", "layer": "classical", "lang": o["lang"], "lemma": o["l"],
                              "parts": [part(p) for p in o["parts"]]}
            _facts = out
    return _facts


def facts(word: str) -> dict | None:
    """Etymikon's parts for this word, or None (an origin alone, nothing, or not in Etymikon)."""
    return _load().get(word.lower())


def message(word: str, meaning: str, facts: dict) -> str:
    """The step's input: the word, its card meaning, and the facts' parts (form, kind, gloss)."""
    parts = []
    for p in facts["parts"]:
        q = {"form": p["form"], "kind": p.get("kind")}
        if p.get("gloss"):
            q["gloss"] = p["gloss"][:GLOSS_CHARS]
        if p.get("lang"):
            q["lang"] = p["lang"]
        parts.append(q)
    f = {"parts": parts}
    if facts.get("lemma"):
        f["from"] = f"{facts['lang']} {facts['lemma']}"
    return json.dumps({"word": word, "meaning": meaning, "facts": f}, ensure_ascii=False)


def parse(text: str, word: str) -> dict:
    """→ {"parts": [...], "literal": str} or {"none": reason}. Raises ValueError on anything production
    couldn't show: bad JSON, unknown kind or reason, or pieces that don't join back to the word."""
    raw = re.sub(r"^```(json)?\s*|\s*```$", "", text.strip(), flags=re.M).strip()
    d, _ = json.JSONDecoder().raw_decode(raw[raw.index("{"):])
    if "none" in d:
        if d["none"] not in REASONS:
            raise ValueError(f"bad reason {d['none']!r}")
        return {"none": d["none"]}
    # hyphens are the app's to draw (in-, -ous), not part of the letters
    parts = [{"text": str(p["text"]).replace("-", "").strip(), "kind": p["kind"], "gloss": first_sense(p.get("gloss"))}
             for p in d["parts"]]
    if any(p["kind"] not in KINDS for p in parts):
        raise ValueError(f"bad kind in {parts}")
    joined = "".join(p["text"] for p in parts)
    if joined.lower() != word.lower() or len(parts) < 2:
        raise ValueError(f"pieces join to {joined!r}, not {word!r}")
    return {"parts": parts, "literal": str(d.get("literal") or "").strip()}


def first_sense(gloss) -> str | None:
    """A gloss is one or two words under its part: "toward, to" → "toward" (a list pushes the glosses apart)."""
    g = re.split(r"[,;/]| or ", str(gloss or ""))[0].strip()
    return g or None


def decide(text: str, word: str) -> dict:
    """What production stores for a model answer: parse()'s result, with two code checks on top: an answer
    that can't be shown is none ('invalid'), and so is a split that glosses nothing (it teaches nothing)."""
    try:
        a = parse(text, word)
    except (ValueError, KeyError, TypeError) as exc:
        print(f"[anatomy] {word!r}: unusable answer ({exc})")
        return {"none": "invalid"}
    if "parts" in a and not any(p["gloss"] for p in a["parts"]):
        return {"none": "no_glosses"}
    return a


def write(con, lexicon_id: int, env: dict) -> list:
    """The card's anatomy, if it has none yet. No parts in the facts: none, without a model call.
    A failed call leaves it empty for the backfill. → call rows."""
    row = con.execute("SELECT headword, anatomy FROM lexicon WHERE id=?", (lexicon_id,)).fetchone()
    if not row or row["anatomy"] is not None:
        return []
    word, f, calls = row["headword"], facts(row["headword"]), []
    if f is None:
        result = {"none": "no_facts"}
    else:
        sense = con.execute("SELECT pos, gloss FROM senses WHERE lexicon_id=? ORDER BY ord LIMIT 1",
                            (lexicon_id,)).fetchone()
        meaning = f"({sense['pos']}) {sense['gloss']}" if sense and sense["pos"] else (sense["gloss"] if sense else "")
        try:
            raw, _ = G.call_model(PROMPT, message(word, meaning, f), env, purpose="anatomy", primary=MODEL)
            calls.append(G.last_call())
        except Exception as exc:
            print(f"[anatomy] {word!r} failed ({exc})")
            return calls
        result = decide(raw, word)
    with db._lock:
        con.execute("UPDATE lexicon SET anatomy=? WHERE id=? AND anatomy IS NULL",
                    (json.dumps(result, ensure_ascii=False), lexicon_id))
        con.commit()
    return calls


def for_card(stored: str | None) -> dict | None:
    """The API's card field: the parts and literal line, or None (nothing to show, or not written yet)."""
    a = json.loads(stored) if stored else None
    return a if a and "parts" in a else None


def backfill() -> None:
    from . import engine
    env, con, cost = engine.model_env(), db.connect(), 0.0
    ids = [r[0] for r in con.execute("SELECT DISTINCT l.id FROM lexicon l JOIN words w ON w.lexicon_id = l.id "
                                     "WHERE l.anatomy IS NULL AND w.status != 'deleted' ORDER BY l.id")]
    print(f"[anatomy] {len(ids)} cards without anatomy")
    for i, lid in enumerate(ids, 1):
        calls = write(con, lid, env)
        cost += db.record_calls(con, None, None, calls, engine.PRICES, day=db.server_day())
        con.commit()
        if i % 20 == 0:
            print(f"[anatomy] {i}/{len(ids)}")
    shown = con.execute("SELECT count(*) FROM lexicon WHERE anatomy LIKE '{\"parts\"%'").fetchone()[0]
    print(f"[anatomy] done: {shown} cards show anatomy, ${cost:.4f}")
    con.close()


if __name__ == "__main__":
    if sys.argv[1:] == ["backfill"]:
        db.init()
        backfill()
    else:
        print(__doc__)
