"""Spelling judge eval (D96, D55, D54; diagrams/eval-spelling.md). A word Wiktionary doesn't have goes to a judge
with up to five real dictionary words spelled like it (service.dictionary.near_misses, frozen in the golden set):
answer one of them (a misspelling: save that word), "real" (the AI writes its card) or "unknown" (Unverified).
LLMs get production's prompt (dictionary.SPELLING_SYSTEM); Jev gets production's question
(typesafe.spelling_question), whose probability allows a confidence threshold. Golden set:
data/evals/golden/spelling.json (judged=true items only; the rest are code paths, checked by tests).

Headline: wrong corrections (saving a different word than meant teaches the wrong word: worse than Unverified)."""
import hashlib
import json
import pathlib
import statistics
import time
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone

from service import dictionary, typesafe

from . import results

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
GOLDEN = ROOT / "data" / "evals" / "golden" / "spelling.json"
THRESHOLDS = (0.5, 0.6, 0.7, 0.8, 0.9)
SCHEMA = """
CREATE TABLE IF NOT EXISTS spelling_runs (
    id INTEGER PRIMARY KEY AUTOINCREMENT, model_name TEXT NOT NULL, spec TEXT NOT NULL,
    dataset TEXT NOT NULL,          -- golden-set version: only same-version runs compare
    prompt TEXT NOT NULL,           -- hash of the prompt (or Jev's question): only same-prompt runs compare
    started_at TEXT NOT NULL, finished_at TEXT
);
CREATE TABLE IF NOT EXISTS spelling_answers (
    run_id INTEGER NOT NULL, item_id TEXT NOT NULL, ok INTEGER NOT NULL, error TEXT,
    answer TEXT, p REAL,            -- p: Jev's probability of its answer (NULL for LLMs)
    raw TEXT, seconds REAL, cost_usd REAL,
    PRIMARY KEY (run_id, item_id)
);
"""


def connect():
    con = results.connect()
    con.executescript(SCHEMA)
    return con


def load() -> list:
    return [it for it in json.loads(GOLDEN.read_text())["items"] if it["judged"]]


def version(items: list = None) -> str:
    return hashlib.sha1(json.dumps(items or load(), sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:10]


def expected(it: dict) -> str:
    e = it["expect"]
    return e["word"] if e["kind"] == "correct" else e["kind"]


def accepted(it: dict) -> set:
    """The expected answer plus any equally right ones (expect.also): a tie the typed letters can't break,
    or the meant word in another form."""
    return {expected(it), *it["expect"].get("also", [])}


def parse(text: str, candidates: list) -> str:
    import re
    d = json.loads(re.sub(r"^```(json)?\s*|\s*```$", "", text.strip(), flags=re.M).strip())
    a = str(d["answer"]).strip().lower()
    if a not in candidates and a not in ("real", "unknown"):
        raise ValueError(f"answer not offered: {a!r}")
    return a


def judge(name: str, workers: int = 8) -> int:
    """One registry model over every judged item."""
    spec, items, con = results.spec(name), load(), connect()
    if spec["provider"] == "typesafe":
        from . import jev
        prompt = "jev:" + hashlib.sha1(json.dumps(typesafe.spelling_question(["x"]), sort_keys=True).encode()).hexdigest()[:8]

        def one(it):
            t0 = time.time()
            try:
                out = jev.ask({"typed": it["typed"], "candidates": it["candidates"]},
                              {"meant": typesafe.spelling_question(it["candidates"])}, spec)
                a = out["answers"]["meant"]
                return (it["id"], 1, None, a["choice"], a["probabilities"][a["choice"]], json.dumps(a),
                        time.time() - t0, out["cost"])
            except Exception as exc:  # a failed call is a result too (counted), not a crash
                return it["id"], 0, str(exc)[:300], None, None, None, time.time() - t0, 0.0
    else:
        from .sentences import model_caller
        _, call = model_caller(name)
        prompt = hashlib.sha1(dictionary.SPELLING_SYSTEM.encode()).hexdigest()[:10]

        def one(it):
            t0 = time.time()
            try:
                out = call(dictionary.SPELLING_SYSTEM, dictionary.spelling_message(it["typed"], it["candidates"]))
                return (it["id"], 1, None, parse(out["text"], it["candidates"]), None, out["text"],
                        time.time() - t0, out["cost"])
            except Exception as exc:
                return it["id"], 0, str(exc)[:300], None, None, None, time.time() - t0, 0.0
    run_id = con.execute("INSERT INTO spelling_runs (model_name, spec, dataset, prompt, started_at) VALUES (?,?,?,?,?)",
                         (name, json.dumps(spec), version(items), prompt,
                          datetime.now(timezone.utc).isoformat())).lastrowid
    with ThreadPoolExecutor(workers) as pool:
        rows = [(run_id, *r) for r in pool.map(one, items)]
    con.executemany("INSERT INTO spelling_answers VALUES (?,?,?,?,?,?,?,?,?)", rows)
    con.execute("UPDATE spelling_runs SET finished_at=? WHERE id=?", (datetime.now(timezone.utc).isoformat(), run_id))
    con.commit()
    print(f"[spelling] run {run_id} {name}: {line(score(con, run_id))}")
    return run_id


# --- scoring ---------------------------------------------------------------------------------

def _score(answers: dict, items: list) -> dict:
    """answers: item_id → answer | None (failed)."""
    by_cat, wrong_fix, missed, n_ok = defaultdict(list), 0, 0, 0
    for it in items:
        got, ok = answers.get(it["id"]), accepted(it)
        by_cat[it["category"]].append(got in ok)
        n_ok += got in ok
        if got not in (None, "real", "unknown") and got not in ok:
            wrong_fix += 1          # saved a different word than meant
        if it["expect"]["kind"] == "correct" and got in ("real", "unknown", None):
            missed += 1             # a fixable typo left for the reader to fix
    fixable = sum(it["expect"]["kind"] == "correct" for it in items)
    return {"n": len(items), "failed": sum(answers.get(it["id"]) is None for it in items),
            "accuracy": n_ok / len(items), "wrong_fix": wrong_fix,
            "missed": missed, "fixable": fixable,
            "categories": {c: (sum(v), len(v)) for c, v in sorted(by_cat.items())}}


def _rows(con, run_id: int) -> list:
    return con.execute("SELECT * FROM spelling_answers WHERE run_id=?", (run_id,)).fetchall()


def score(con, run_id: int) -> dict:
    items, rows = load(), _rows(con, run_id)
    s = _score({r["item_id"]: r["answer"] for r in rows}, items)
    s["usd_per_1k"] = 1000 * sum(r["cost_usd"] or 0 for r in rows) / max(1, len(rows))
    secs = sorted(r["seconds"] for r in rows)
    s["p50_s"] = statistics.median(secs) if secs else None
    s["p90_s"] = secs[int(0.9 * (len(secs) - 1))] if secs else None
    return s


def thresholds(con, jev_run: int) -> list:
    """Jev's answer counts only at or above the threshold; below it, the word is treated as "unknown"."""
    items, rows = load(), _rows(con, jev_run)
    out = []
    for t in THRESHOLDS:
        a = {r["item_id"]: (r["answer"] if (r["p"] or 0) >= t else "unknown") if r["ok"] else None for r in rows}
        out.append((t, _score(a, items)))
    return out


def line(s: dict) -> str:
    return (f"right {s['accuracy']:.0%} of {s['n']} · wrong corrections {s['wrong_fix']} · typos left unfixed "
            f"{s['missed']}/{s['fixable']} · failed {s['failed']} · ${s.get('usd_per_1k', 0):.3f}/1k · "
            f"p50 {s.get('p50_s') or 0:.1f}s p90 {s.get('p90_s') or 0:.1f}s")


def report() -> list:
    con, items = connect(), load()
    out = [f"Spelling judge — {len(items)} judged items (dataset {version(items)})"]
    runs = con.execute("SELECT max(id) id, model_name FROM spelling_runs WHERE dataset=? AND finished_at IS NOT NULL "
                       "GROUP BY model_name ORDER BY model_name", (version(items),)).fetchall()
    for r in runs:
        s = score(con, r["id"])
        out.append(f"  run {r['id']:>3} {r['model_name']:<30} {line(s)}")
        out.append("      " + " · ".join(f"{c} {a}/{n}" for c, (a, n) in s["categories"].items()))
        if results.spec(r["model_name"])["provider"] == "typesafe":
            out.append("      threshold → right · wrong corrections · typos left unfixed")
            out += [f"      {t:.1f}  {s2['accuracy']:.0%} · {s2['wrong_fix']} · {s2['missed']}/{s2['fixable']}"
                    for t, s2 in thresholds(con, r["id"])]
    return out


def mistakes(name: str) -> list:
    """The latest run's wrong answers, for reading."""
    con, items = connect(), {it["id"]: it for it in load()}
    run = con.execute("SELECT max(id) FROM spelling_runs WHERE model_name=?", (name,)).fetchone()[0]
    out = []
    for r in _rows(con, run):
        it = items[r["item_id"]]
        if r["answer"] not in accepted(it):
            p = "" if r["p"] is None else f" p={r['p']:.2f}"
            out.append(f"{it['id']} {it['typed']!r:22} want {expected(it)!r:16} got {r['answer']!r}{p} {r['error'] or ''}")
    return out
