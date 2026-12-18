"""Word anatomy (UX-38): how a word is built, from Etymikon's facts (data/etymikon/, CC BY-SA 4.0).
The model step (prompts/anatomy.md) lines the facts' parts up with the English spelling and glosses them, or
answers none. message() and parse() are shared by production and the eval (src/evals/anatomy.py)."""
import json
import re

KINDS = ("prefix", "root", "suffix")
REASONS = ("misleads", "ending_only", "obscure", "unalignable")
GLOSS_CHARS = 90  # Etymikon glosses run long; the step needs the gist, not the whole entry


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
    parts = [{"text": str(p["text"]).replace("-", "").strip(), "kind": p["kind"], "gloss": (p.get("gloss") or None)} for p in d["parts"]]
    if any(p["kind"] not in KINDS for p in parts):
        raise ValueError(f"bad kind in {parts}")
    joined = "".join(p["text"] for p in parts)
    if joined.lower() != word.lower() or len(parts) < 2:
        raise ValueError(f"pieces join to {joined!r}, not {word!r}")
    return {"parts": parts, "literal": str(d.get("literal") or "").strip()}
