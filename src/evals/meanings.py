"""Meaning-judge eval (D78, D55): how well does a model grade what a user says a word means?
Golden set: data/evals/golden/meanings.json (append-only), written by Claude Code with a provisional
`expected`; the founder's blind label is gold where it exists (disagreements are listed, his label wins).

What matters:
  let through  share of gold close/wrong answers called right (praise for a half-known word: the risky direction)
  rejected     share of gold right answers called wrong
  pipeline     production's shape: Jev ✓ at the threshold, the LLM for the rest (practice.judge_meaning)
"""
import hashlib
import html as html_mod
import json
import pathlib
import random
import statistics
import time
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone

from . import dataset, results

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
GOLDEN = ROOT / "data" / "evals" / "golden" / "meanings.json"
PROMPT = ROOT / "prompts" / "exercises" / "meaning-judge.md"
PAGE = ROOT / "output" / "evals" / "meanings-label.html"
VERDICTS = ("right", "close", "wrong")
THRESHOLDS = (0.5, 0.7, 0.8, 0.9, 0.95)

SCHEMA = """
CREATE TABLE IF NOT EXISTS meaning_labels (
    item_id TEXT NOT NULL, rater TEXT NOT NULL, label TEXT NOT NULL, at TEXT NOT NULL,
    PRIMARY KEY (item_id, rater)
);
CREATE TABLE IF NOT EXISTS meaning_runs (
    id INTEGER PRIMARY KEY AUTOINCREMENT, model_name TEXT NOT NULL, spec TEXT NOT NULL,
    dataset TEXT NOT NULL,          -- golden-set version: only same-version runs compare
    prompt TEXT NOT NULL,           -- hash of the judge prompt (or Jev's question): only same-prompt runs compare
    started_at TEXT NOT NULL, finished_at TEXT
);
CREATE TABLE IF NOT EXISTS meaning_verdicts (
    run_id INTEGER NOT NULL, item_id TEXT NOT NULL, ok INTEGER NOT NULL, error TEXT,
    verdict TEXT, reason TEXT, p_right REAL, raw TEXT, seconds REAL, cost_usd REAL,
    PRIMARY KEY (run_id, item_id)
);
"""


def connect():
    con = results.connect()
    con.executescript(SCHEMA)
    return con


def load() -> list:
    return json.loads(GOLDEN.read_text())["items"]


def version(items: list = None) -> str:
    h = hashlib.sha1()
    for it in items or load():
        h.update(f"{it['id']}|{it['word']}|{it['answer']}".encode())
    return h.hexdigest()[:10]


def read_labels(con) -> dict:
    return {(r["item_id"], r["rater"]): r["label"] for r in con.execute("SELECT * FROM meaning_labels")}


def gold(items: list, labels: dict) -> dict:
    """item_id → the founder's label, else Claude's provisional `expected`."""
    return {it["id"]: labels.get((it["id"], "founder")) or it["expected"] for it in items}


def disagreements(items: list, labels: dict) -> list:
    return [it for it in items if labels.get((it["id"], "founder")) not in (None, it["expected"])]


# --- the founder's blind labels ---------------------------------------------------------------

def write_page() -> None:
    """Every unlabelled item, shuffled, without category or Claude's answer: word, its card's meanings, the
    answer, three buttons. Saves in the browser; Export writes meanings-labels.json for `meanings import`."""
    con = connect()
    labels = read_labels(con)
    todo = [it for it in load() if (it["id"], "founder") not in labels]
    random.Random(7).shuffle(todo)
    esc = html_mod.escape
    cards = "".join(
        f'<div class="card" data-key="{it["id"]}"><div class="word">{esc(it["word"])}</div>'
        f'<ol class="def">{"".join(f"<li>{esc(m)}</li>" for m in dataset.card_meanings(it["word"]))}</ol>'
        f'<p>“{esc(it["answer"])}”</p><div class="btns">'
        + "".join(f'<button data-v="{v}">{i + 1} · {v}</button>' for i, v in enumerate(VERDICTS))
        + "</div></div>" for it in todo)
    PAGE.parent.mkdir(parents=True, exist_ok=True)
    PAGE.write_text(f"""<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><title>Meaning labels</title>
<style>
:root {{ --bg:#faf8f4; --fg:#26221c; --muted:#6d675e; --card:#fff; --line:#ddd5c8; --on:#8a6d3b; }}
@media (prefers-color-scheme: dark) {{ :root {{ --bg:#1c1a17; --fg:#eee8dd; --muted:#a39c90; --card:#26231f;
  --line:#3a352e; --on:#d7b36a; }} }}
body {{ font-family: Georgia, serif; background:var(--bg); color:var(--fg); margin:0; padding:1.5rem 16px 5rem; }}
.wrap {{ max-width: 680px; margin: 0 auto; }}
h1 {{ font: 600 1.2rem -apple-system, sans-serif; }}
.intro, .def, .bar {{ font-family: -apple-system, sans-serif; color: var(--muted); font-size: .88rem; }}
.card {{ background: var(--card); border: 1px solid var(--line); border-radius: 10px; padding: 1rem; margin: 1rem 0; }}
.card.done {{ opacity: .55; }}
.word {{ font: 600 1.1rem -apple-system, sans-serif; }}
.def {{ margin: .4rem 0; padding-left: 1.2rem; }}
.card p {{ font-size: 1.08rem; line-height: 1.6; margin: .6rem 0; }}
.btns {{ display: flex; gap: .5rem; flex-wrap: wrap; }}
button {{ font: .9rem -apple-system, sans-serif; padding: .45rem .8rem; border-radius: 8px;
  border: 1px solid var(--line); background: transparent; color: var(--fg); cursor: pointer; }}
button.on {{ background: var(--on); color: var(--bg); border-color: var(--on); }}
.bar {{ position: fixed; bottom: 0; left: 0; right: 0; background: var(--bg); border-top: 1px solid var(--line);
  padding: .7rem 16px; display: flex; justify-content: space-between; align-items: center; }}
</style></head><body><div class="wrap">
<h1>Meaning judge: your labels</h1>
<p class="intro">Each card: a word, its dictionary meanings, and what a user typed when asked what the word means.
Grade the answer as the app should. <b>right</b>: they know a meaning (any listed one, or another real one),
including what makes the word itself; synonyms, examples and typos are fine. <b>close</b>: the general idea, but
it would fit a plainer word just as well. <b>wrong</b>: another meaning or word, the opposite, too vague, not
English, or no real attempt. Keys 1/2/3 label the next open card. Saves in this browser; Export when done.</p>
{cards}
</div><div class="bar"><span id="count"></span><button id="export">Export meanings-labels.json</button></div>
<script>
const K = 'retain-meaning-labels'; let L = {{}};
try {{ L = JSON.parse(localStorage.getItem(K) || '{{}}'); }} catch (e) {{}}
const save = () => {{ try {{ localStorage.setItem(K, JSON.stringify(L)); }} catch (e) {{}} }};
const cards = [...document.querySelectorAll('.card')];
function paint() {{
  cards.forEach(c => {{ const v = L[c.dataset.key]; c.classList.toggle('done', !!v);
    c.querySelectorAll('button').forEach(b => b.classList.toggle('on', b.dataset.v === v)); }});
  document.getElementById('count').textContent = Object.keys(L).length + ' / ' + cards.length + ' labelled';
}}
cards.forEach(c => c.querySelectorAll('button').forEach(b => b.onclick = () => {{ L[c.dataset.key] = b.dataset.v; save(); paint(); }}));
document.addEventListener('keydown', e => {{
  const v = {{'1':'right','2':'close','3':'wrong'}}[e.key]; if (!v) return;
  const c = cards.find(c => !L[c.dataset.key]); if (!c) return;
  L[c.dataset.key] = v; save(); paint(); c.scrollIntoView({{block: 'center'}});
}});
document.getElementById('export').onclick = () => {{
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([JSON.stringify({{labels: L}}, null, 1)], {{type: 'application/json'}}));
  a.download = 'meanings-labels.json'; a.click();
}};
paint();
</script></body></html>""")
    print(f"[meanings] wrote {PAGE} ({len(todo)} to label)")


def import_labels(path: str, rater: str = "founder") -> None:
    data = json.loads(pathlib.Path(path).read_text())
    known = {it["id"] for it in load()}
    labels = {k: v for k, v in data.get("labels", {}).items() if k in known and v in VERDICTS}
    con = connect()
    now = datetime.now(timezone.utc).isoformat()
    con.executemany("INSERT OR REPLACE INTO meaning_labels VALUES (?,?,?,?)",
                    [(k, rater, v, now) for k, v in labels.items()])
    con.commit()
    print(f"[meanings] {len(labels)} labels imported as '{rater}'")
    for it in disagreements(load(), read_labels(con)):
        print(f"  {it['id']} {it['word']}: “{it['answer']}” Claude {it['expected']} → yours {labels.get(it['id'])}")


# --- running a judge -------------------------------------------------------------------------

def message(it: dict) -> str:
    """Exactly what production sends: the card's meanings, then the answer."""
    from service import practice
    return practice.meaning_message(it["word"], dataset.card_meanings(it["word"]), it["answer"])


def parse(text: str) -> dict:
    raw = text.strip()
    d, _ = json.JSONDecoder().raw_decode(raw[raw.index("{"):])
    if d.get("verdict") not in VERDICTS:
        raise ValueError(f"bad verdict {d.get('verdict')!r}")
    return d


def _start(con, name: str, spec: dict, prompt: str, items: list) -> int:
    return con.execute("INSERT INTO meaning_runs (model_name, spec, dataset, prompt, started_at) VALUES (?,?,?,?,?)",
                       (name, json.dumps(spec), version(items), prompt,
                        datetime.now(timezone.utc).isoformat())).lastrowid


def _finish(con, run_id: int, rows: list) -> None:
    con.executemany("INSERT INTO meaning_verdicts VALUES (?,?,?,?,?,?,?,?,?,?)", rows)
    con.execute("UPDATE meaning_runs SET finished_at=? WHERE id=?", (datetime.now(timezone.utc).isoformat(), run_id))
    con.commit()
    print(f"[meanings] run {run_id}: {line(score(con, run_id))}")


def judge(name: str, workers: int = 8) -> int:
    """One registry model over every item (Jev asks production's question; an LLM gets production's prompt).
    Scored at report time against current gold, so labels that arrive later still count."""
    from . import sentences
    spec = results.spec(name)
    items, con = load(), connect()
    if spec["provider"] == "typesafe":
        from service import typesafe

        from . import jev
        q = typesafe.meaning_question()
        prompt = "jev:" + hashlib.sha1(json.dumps(q, sort_keys=True).encode()).hexdigest()[:8]

        def one(it):
            t0 = time.time()
            try:
                out = jev.ask({"word": it["word"], "meanings": dataset.card_meanings(it["word"]), "answer": it["answer"]},
                              {"verdict": q}, spec)
                a = out["answers"]["verdict"]
                return (it["id"], 1, None, a["choice"], None, a["probabilities"]["right"], json.dumps(a),
                        time.time() - t0, out["cost"])
            except Exception as exc:
                return it["id"], 0, str(exc)[:300], None, None, None, None, time.time() - t0, 0.0
    else:
        _, call = sentences.model_caller(name)
        system = PROMPT.read_text()
        prompt = hashlib.sha1(system.encode()).hexdigest()[:10]

        def one(it):
            t0 = time.time()
            try:
                out = call(system, message(it))
                d = parse(out["text"])
                return it["id"], 1, None, d["verdict"], d.get("reason"), None, out["text"], time.time() - t0, out["cost"]
            except Exception as exc:  # a failed call is a result too (counted), not a crash
                return it["id"], 0, str(exc)[:300], None, None, None, None, time.time() - t0, 0.0
    run_id = _start(con, name, spec, prompt, items)
    with ThreadPoolExecutor(workers) as pool:
        rows = [(run_id, *r) for r in pool.map(one, items)]
    _finish(con, run_id, rows)
    return run_id


# --- scoring ---------------------------------------------------------------------------------

def _score(verdicts: dict, items: list, g: dict) -> dict:
    """verdicts: item_id → verdict | None (failed). Shares are of items with that gold."""
    right = [it for it in items if g[it["id"]] == "right"]
    not_right = [it for it in items if g[it["id"]] != "right"]
    by_cat = defaultdict(list)
    for it in items:
        by_cat[it["category"]].append(verdicts.get(it["id"]) == g[it["id"]])
    return {"n": len(items),
            "failed": sum(verdicts.get(it["id"]) is None for it in items),
            "accuracy": sum(verdicts.get(it["id"]) == g[it["id"]] for it in items) / len(items),
            "let_through": sum(verdicts.get(it["id"]) == "right" for it in not_right) / max(1, len(not_right)),
            "rejected": sum(verdicts.get(it["id"]) == "wrong" for it in right) / max(1, len(right)),
            "categories": {c: (sum(v), len(v)) for c, v in sorted(by_cat.items())}}


def _rows(con, run_id: int) -> list:
    return con.execute("SELECT * FROM meaning_verdicts WHERE run_id=?", (run_id,)).fetchall()


def score(con, run_id: int) -> dict:
    items, rows = load(), _rows(con, run_id)
    s = _score({r["item_id"]: r["verdict"] for r in rows}, items, gold(items, read_labels(con)))
    s["usd_per_1k"] = 1000 * sum(r["cost_usd"] or 0 for r in rows) / max(1, len(rows))
    s["p50_s"] = statistics.median(r["seconds"] for r in rows) if rows else None
    return s


def thresholds(con, jev_run: int) -> list:
    """For each threshold: share of gold-right answers Jev accepts alone, and of close/wrong ones it lets through."""
    items = load()
    g, p = gold(items, read_labels(con)), {r["item_id"]: r["p_right"] for r in _rows(con, jev_run)}
    right = [it["id"] for it in items if g[it["id"]] == "right"]
    other = [it["id"] for it in items if g[it["id"]] != "right"]
    return [(t, sum((p.get(i) or 0) >= t for i in right) / len(right),
             sum((p.get(i) or 0) >= t for i in other) / len(other)) for t in THRESHOLDS]


def pipeline(con, jev_run: int, llm_run: int, at: float) -> dict:
    """Production's shape scored: code refuses a non-English answer (counted as wrong: no credit), then Jev ✓ when
    p_right ≥ at, otherwise the LLM's verdict. An answer that code routes to the sentence judge (it uses the word
    and isn't a definition of it, practice.answer_kind) isn't this judge's to grade: left out, and counted."""
    from service.practice import answer_kind, in_english
    everything = load()
    items = [it for it in everything if answer_kind(it["answer"], it["word"]) == "meaning"]
    p = {r["item_id"]: r["p_right"] for r in _rows(con, jev_run)}
    llm = {r["item_id"]: r["verdict"] for r in _rows(con, llm_run)}
    v = {it["id"]: "wrong" if not in_english(it["answer"]) else "right" if (p.get(it["id"]) or 0) >= at
         else llm.get(it["id"]) for it in items}
    s = _score(v, items, gold(items, read_labels(con)))
    s["jev_share"] = sum((p.get(it["id"]) or 0) >= at for it in items) / len(items)
    s["to_sentences"] = len(everything) - len(items)
    return s


def line(s: dict) -> str:
    out = (f"n={s['n']} accuracy {s['accuracy']:.0%} · let through {s['let_through']:.0%} · "
           f"rejected {s['rejected']:.0%} · failed {s['failed']}")
    if "usd_per_1k" in s:
        out += f" · ${s['usd_per_1k']:.3f}/1k · p50 {s['p50_s']:.1f}s"
    if "jev_share" in s:
        out += f" · Jev decided {s['jev_share']:.0%} · {s['to_sentences']} routed to the sentence judge"
    return out


def report() -> list:
    con, items = connect(), load()
    labels = read_labels(con)
    labelled = sum((it["id"], "founder") in labels for it in items)
    out = [f"Meaning judge — {len(items)} items, {labelled} founder-labelled "
           f"({len(items) - labelled} provisional), {len(disagreements(items, labels))} disagreements"]
    runs = con.execute("SELECT max(id) id, model_name FROM meaning_runs WHERE dataset=? AND finished_at IS NOT NULL "
                       "GROUP BY model_name ORDER BY model_name", (version(items),)).fetchall()
    jev_ids = {r["id"] for r in runs if results.spec(r["model_name"])["provider"] == "typesafe"}
    for r in runs:
        s = score(con, r["id"])
        out.append(f"  run {r['id']:>3} {r['model_name']:<28} {line(s)}")
        out.append("      " + " · ".join(f"{c} {a}/{n}" for c, (a, n) in s["categories"].items()))
    from service.practice import RIGHT_AT
    for j in sorted(jev_ids):
        out.append(f"  Jev run {j}: threshold → gold-right accepted alone · close/wrong let through")
        out += [f"      {t:.2f}  {a:.0%}  {b:.0%}" for t, a, b in thresholds(con, j)]
        out += [f"  pipeline Jev@{RIGHT_AT} + {r['model_name']}: {line(pipeline(con, j, r['id'], RIGHT_AT))}"
                for r in runs if r["id"] not in jev_ids]
    return out
