"""Word-anatomy eval (UX-38, D55): which model lines Etymikon's parts up with the spelling, glosses them and writes
the literal line best, and knows when to show nothing. Golden set: data/evals/golden/anatomy.json (65 of the
founder's words, frozen facts). Models get production's prompt (prompts/anatomy.md) and message
(service.anatomy.message); an answer service.anatomy.parse rejects counts as failed (production shows nothing).

Scored by code: show/none decision (expect.either: none or a shown answer graded good), false shows (expected none:
the risky direction), misses,
exact split, kinds, gloss matches (a lower bound: free text). Then a blind packet of every shown answer is graded
good / misleading (export → grades.json → import), since glosses and the literal line are free text."""
import hashlib
import json
import pathlib
import random
import statistics
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone

from service import anatomy

from . import results, sentences

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
GOLDEN = ROOT / "data" / "evals" / "golden" / "anatomy.json"
PROMPT = ROOT / "prompts" / "anatomy.md"
PACKETS = ROOT / "output" / "evals" / "anatomy-packets"
RUBRIC = ("Each entry: a word, its meaning, and how a model split it (parts with glosses, and a literal line). "
          "good: every gloss is a true sense of that part, the one that explains today's meaning, the split is sensible "
          "and the literal line reads true. misleading: a learner would come away believing something false, or a "
          "part's gloss points away from the word's meaning. An entry can be neither (true but clumsy or unhelpful).")
SCHEMA = """
CREATE TABLE IF NOT EXISTS anatomy_runs (
    id INTEGER PRIMARY KEY AUTOINCREMENT, model_name TEXT NOT NULL, spec TEXT NOT NULL,
    dataset TEXT NOT NULL,          -- golden-set version: only same-version runs compare
    prompt TEXT NOT NULL,           -- hash of the prompt: only same-prompt runs compare
    started_at TEXT NOT NULL, finished_at TEXT
);
CREATE TABLE IF NOT EXISTS anatomy_answers (
    run_id INTEGER NOT NULL, item_id TEXT NOT NULL, ok INTEGER NOT NULL, error TEXT,
    answer TEXT,                    -- parsed JSON: {"parts", "literal"} or {"none"}
    raw TEXT, seconds REAL, cost_usd REAL,
    PRIMARY KEY (run_id, item_id)
);
CREATE TABLE IF NOT EXISTS anatomy_grades (
    run_id INTEGER NOT NULL, item_id TEXT NOT NULL, grader TEXT NOT NULL,
    good INTEGER NOT NULL, misleading INTEGER NOT NULL, at TEXT NOT NULL,
    PRIMARY KEY (run_id, item_id, grader)
);
"""


def connect():
    con = results.connect()
    con.executescript(SCHEMA)
    return con


def load() -> list:
    return json.loads(GOLDEN.read_text())["items"]


def version(items: list = None) -> str:
    return hashlib.sha1(json.dumps(items or load(), sort_keys=True, ensure_ascii=False).encode()).hexdigest()[:10]


def meaning(it: dict) -> str:
    m = it["meaning"]
    return f"({m['pos']}) {m['definition']}" if m.get("pos") else m["definition"]


def judge(name: str, workers: int = 8) -> int:
    """One registry model over every item."""
    spec, call = sentences.model_caller(name)
    items, con, system = load(), connect(), PROMPT.read_text()

    def one(it):
        t0, out = time.time(), None
        try:
            out = call(system, anatomy.message(it["word"], meaning(it), it["facts"]))
            a = anatomy.parse(out["text"], it["word"])
            return it["id"], 1, None, json.dumps(a, ensure_ascii=False), out["text"], time.time() - t0, out["cost"]
        except Exception as exc:  # a failed answer is a result too (production shows nothing), not a crash
            return (it["id"], 0, str(exc)[:300], None, out and out["text"], time.time() - t0,
                    out["cost"] if out else 0.0)

    run_id = con.execute("INSERT INTO anatomy_runs (model_name, spec, dataset, prompt, started_at) VALUES (?,?,?,?,?)",
                         (name, json.dumps(spec), version(items), hashlib.sha1(system.encode()).hexdigest()[:10],
                          datetime.now(timezone.utc).isoformat())).lastrowid
    with ThreadPoolExecutor(workers) as pool:
        rows = [(run_id, *r) for r in pool.map(one, items)]
    con.executemany("INSERT INTO anatomy_answers VALUES (?,?,?,?,?,?,?,?)", rows)
    con.execute("UPDATE anatomy_runs SET finished_at=? WHERE id=?", (datetime.now(timezone.utc).isoformat(), run_id))
    con.commit()
    print(f"[anatomy] run {run_id} {name}: {line(score(con, run_id))}")
    return run_id


# --- scoring ---------------------------------------------------------------------------------

def _norm(s) -> str:
    return " ".join(str(s or "").lower().replace("-", " ").replace("the ", "").replace("a ", "").split())


def _splits(it: dict) -> list:
    return [[p["text"] for p in it["expect"]["parts"]], *it["expect"].get("other_splits", [])]


def score(con, run_id: int) -> dict:
    items = load()
    rows = {r["item_id"]: r for r in con.execute("SELECT * FROM anatomy_answers WHERE run_id=?", (run_id,))}
    grades = {r["item_id"]: r for r in con.execute(
        "SELECT item_id, min(good) good, max(misleading) misleading FROM anatomy_grades WHERE run_id=? "
        "GROUP BY item_id", (run_id,))}
    s = {"n": len(items), "failed": 0, "right_call": 0, "false_show": 0, "missed": 0, "split": 0, "kinds": 0,
         "gloss_hit": 0, "gloss_n": 0, "shown": 0, "graded": 0, "good": 0, "misleading": 0,
         "n_none": sum(it["expect"]["kind"] == "none" for it in items)}
    s["n_parts"] = s["n"] - s["n_none"]
    for it in items:
        r = rows.get(it["id"])
        a = json.loads(r["answer"]) if r and r["ok"] else {"none": "failed"}
        s["failed"] += not (r and r["ok"])
        shown, want = "parts" in a, it["expect"]["kind"] == "parts"
        either = it["expect"].get("either", False)  # none is right, and so is a shown answer graded good
        g = grades.get(it["id"]) if shown else None
        s["right_call"] += shown == want or (either and (not shown or bool(g and g["good"])))
        s["false_show"] += shown and not want and not either
        s["missed"] += want and not shown
        if shown:
            s["shown"] += 1
            if g:
                s["graded"] += 1
                s["good"] += bool(g["good"])
                s["misleading"] += bool(g["misleading"])
        if not (shown and want):
            continue
        texts = [p["text"].lower() for p in a["parts"]]
        if texts not in [[t.lower() for t in sp] for sp in _splits(it)]:
            continue
        s["split"] += 1
        exp = it["expect"]["parts"]
        if texts == [p["text"].lower() for p in exp]:
            s["kinds"] += all(p["kind"] == e["kind"] for p, e in zip(a["parts"], exp))
            for p, e in zip(a["parts"], exp):
                if e["gloss"]:
                    s["gloss_n"] += 1
                    s["gloss_hit"] += _norm(p["gloss"]) in {_norm(x) for x in [e["gloss"], *e.get("also", [])]}
    costs = [r["cost_usd"] or 0 for r in rows.values()]
    s["usd_per_1k"] = 1000 * sum(costs) / max(1, len(costs))
    s["p50_s"] = statistics.median(r["seconds"] for r in rows.values()) if rows else None
    return s


def line(s: dict) -> str:
    out = (f"n={s['n']} right call {s['right_call']}/{s['n']} · false shows {s['false_show']}/{s['n_none']} · "
           f"missed {s['missed']}/{s['n_parts']} · exact split {s['split']}/{s['n_parts']} · kinds {s['kinds']} · "
           f"gloss matches {s['gloss_hit']}/{s['gloss_n']} · failed {s['failed']}")
    if s["graded"]:
        out += f" · graded {s['graded']}/{s['shown']}: good {s['good']} · misleading {s['misleading']}"
    return out + f" · ${s['usd_per_1k']:.3f}/1k · p50 {s['p50_s']:.1f}s"


def report() -> list:
    con, v = connect(), version()
    out = [f"Word anatomy — {len(load())} items (dataset {v})"]
    for r in con.execute("SELECT max(id) id, model_name FROM anatomy_runs WHERE dataset=? AND finished_at IS NOT NULL "
                         "GROUP BY model_name ORDER BY model_name", (v,)):
        out.append(f"  run {r['id']:>3} {r['model_name']:<30} {line(score(con, r['id']))}")
    return out


def answers(run_id: int) -> list:
    """The run's answers next to the key, for reading."""
    con, out = connect(), []
    rows = {r["item_id"]: r for r in con.execute("SELECT * FROM anatomy_answers WHERE run_id=?", (run_id,))}
    show = lambda a: (" · ".join(f"{p['text']}({p['gloss'] or '—'})" for p in a["parts"]) + f" ⇒ {a['literal']}"
                      if "parts" in a else f"none:{a.get('none') or a.get('reason')}")
    for it in load():
        r = rows.get(it["id"])
        got = show(json.loads(r["answer"])) if r and r["ok"] else f"FAILED {r['error'] if r else 'missing'}"
        out.append(f"{it['id']} {it['word']:<13} key {show(it['expect'])}\n{'':18}got {got}")
    return out


# --- blind grading of glosses and literal lines ------------------------------------------------

def export(run_ids: list) -> None:
    """Every shown answer of these runs, shuffled, without model names or the key; identical answers once."""
    con, items = connect(), {it["id"]: it for it in load()}
    entries, key = {}, {}
    for rid in run_ids:
        for r in con.execute("SELECT * FROM anatomy_answers WHERE run_id=? AND ok=1", (rid,)):
            a = json.loads(r["answer"])
            if "parts" not in a:
                continue
            b = hashlib.sha1(f"{r['item_id']}|{json.dumps(a, sort_keys=True)}".encode()).hexdigest()[:8]
            key.setdefault(b, []).append([rid, r["item_id"]])
            it = items[r["item_id"]]
            entries[b] = {"id": b, "word": it["word"], "meaning": meaning(it),
                          "parts": [f"{p['text']} ({p['gloss'] or '—'})" for p in a["parts"]], "literal": a["literal"]}
    entries = sorted(entries.values(), key=lambda e: e["id"])
    random.Random(5).shuffle(entries)
    out = PACKETS / f"anatomy-{'-'.join(map(str, run_ids))}"
    out.mkdir(parents=True, exist_ok=True)
    (out / "packet.json").write_text(json.dumps({"rubric": RUBRIC, "entries": entries}, indent=1, ensure_ascii=False))
    (out / "_key.json").write_text(json.dumps(key))
    print(f"[anatomy] {len(entries)} entries in {out}/packet.json; write grades.json there: "
          '{"<id>": {"good": true, "misleading": false}, ...}')


def import_grades(folder: str, grader: str) -> None:
    folder = pathlib.Path(folder)
    key = json.loads((folder / "_key.json").read_text())
    grades = json.loads((folder / "grades.json").read_text())
    con, now = connect(), datetime.now(timezone.utc).isoformat()
    con.executemany("INSERT OR REPLACE INTO anatomy_grades VALUES (?,?,?,?,?,?)",
                    [(rid, item, grader, int(v["good"]), int(v["misleading"]), now)
                     for b, v in grades.items() if b in key for rid, item in key[b]])
    con.commit()
    print(f"[anatomy] {len(grades)} grades imported as '{grader}'")
