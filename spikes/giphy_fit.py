"""GIPHY fit spike (2026-11-30, backlog UX-29): if the word card showed GIPHY's top 3 GIFs for a
word, would they help the reader remember it, or mislead?

Searches GIPHY (rating g, top 3 in GIPHY's own order, as an app would have to show them: their
rules forbid reordering or filtering) for each of the founder's saved words (deleted ones left out).
Reads data/service.db read-only. Needs GIPHY_API_KEY_SPIKE (an API beta key, platform Other) in .env.local.

  python3 spikes/giphy_fit.py           search, then write output/giphy_fit.html (labelling page)
  python3 spikes/giphy_fit.py report    counts from output/giphy-fit-labels.json (the page's Export)

GIPHY's rules forbid storing their results: the page only links to their media URLs; delete
output/giphy_fit.html once the counts are recorded."""
import html
import json
import pathlib
import sqlite3
import sys
import time
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))
from bakeoff import load_env  # noqa: E402

FOUNDER = "u_152716439f0d463e"  # the founder's account (the other user is the 235-word dev list)
OUT = ROOT / "output"
PAGE = OUT / "giphy_fit.html"
LABELS = OUT / "giphy-fit-labels.json"
VERDICTS = ("helps", "loose", "wrong")
BAR = {"helps": 0.60, "wrong": 0.10}  # build if ≥ 60% helps and ≤ 10% wrong (proposed, founder to confirm)


def founder_words() -> list:
    """(word, first meaning) for every saved, not-deleted word, A–Z. immutable=1: a snapshot read
    of the live database (a word saved in the last minutes may be missing)."""
    con = sqlite3.connect(f"file:{ROOT / 'data' / 'service.db'}?immutable=1", uri=True)
    rows = con.execute("SELECT word, definition FROM words WHERE user_id = ? AND status != 'deleted'",
                       (FOUNDER,)).fetchall()
    return sorted(rows, key=lambda r: r[0].lower())


def search(key: str, word: str) -> list:
    """GIPHY's top 3 for the word: [{id, title, url}] (fixed_height rendition, URL untouched)."""
    q = urllib.parse.urlencode({"api_key": key, "q": word, "limit": 3, "rating": "g", "lang": "en"})
    with urllib.request.urlopen(f"https://api.giphy.com/v1/gifs/search?{q}", timeout=20) as r:
        data = json.load(r)["data"]
    return [{"id": g["id"], "title": g.get("title", ""), "url": g["images"]["fixed_height"]["url"]} for g in data]


def write_page(results: list) -> None:
    esc = html.escape
    cards = []
    for word, meaning, gifs in results:
        imgs = "".join(f'<img src="{esc(g["url"])}" alt="{esc(g["title"])}" loading="lazy">' for g in gifs)
        btns = ("".join(f'<button data-v="{v}">{i + 1} · {v}</button>' for i, v in enumerate(VERDICTS))
                if gifs else '<span class="none">GIPHY returned nothing (counted as "none")</span>')
        cards.append(f'<div class="card" data-key="{esc(word)}" data-n="{len(gifs)}"><div class="word">{esc(word)}</div>'
                     f'<p class="def">{esc(meaning or "(no meaning stored)")}</p><div class="gifs">{imgs}</div>'
                     f'<div class="btns">{btns}</div></div>')
    empty = json.dumps([w for w, _, g in results if not g])
    OUT.mkdir(exist_ok=True)
    PAGE.write_text(f"""<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1"><title>GIPHY fit</title>
<style>
:root {{ --bg:#faf8f4; --fg:#26221c; --muted:#6d675e; --card:#fff; --line:#ddd5c8; --on:#8a6d3b; }}
@media (prefers-color-scheme: dark) {{ :root {{ --bg:#1c1a17; --fg:#eee8dd; --muted:#a39c90; --card:#26231f;
  --line:#3a352e; --on:#d7b36a; }} }}
body {{ font-family: -apple-system, sans-serif; background:var(--bg); color:var(--fg); margin:0; padding:1.5rem 16px 5rem; }}
.wrap {{ max-width: 760px; margin: 0 auto; }}
h1 {{ font-size: 1.2rem; }}
.intro, .def, .none {{ color: var(--muted); font-size: .9rem; }}
.card {{ background: var(--card); border: 1px solid var(--line); border-radius: 10px; padding: 1rem; margin: 1rem 0; }}
.card.done {{ opacity: .55; }}
.word {{ font-weight: 600; font-size: 1.15rem; }}
.gifs {{ display: flex; gap: .5rem; overflow-x: auto; margin: .6rem 0; }}
.gifs img {{ height: 160px; border-radius: 6px; }}
.btns {{ display: flex; gap: .5rem; flex-wrap: wrap; }}
button {{ font: .9rem -apple-system, sans-serif; padding: .45rem .8rem; border-radius: 8px;
  border: 1px solid var(--line); background: transparent; color: var(--fg); cursor: pointer; }}
button.on {{ background: var(--on); color: var(--bg); border-color: var(--on); }}
.bar {{ position: fixed; bottom: 0; left: 0; right: 0; background: var(--bg); border-top: 1px solid var(--line);
  padding: .7rem 16px; display: flex; justify-content: space-between; align-items: center; }}
.powered {{ color: var(--muted); font-size: .8rem; }}
</style></head><body><div class="wrap">
<h1>GIPHY fit: would these GIFs help you remember the word?</h1>
<p class="intro">Each card: your word, its stored meaning, and GIPHY's top 3 (rating G, GIPHY's own order, exactly what
the app could show). Judge the set as a whole. <b>helps</b>: the GIFs show the meaning; you'd remember the word by them.
<b>loose</b>: the mood is roughly right but they don't teach the word (harmless, not useful). <b>wrong</b>: another
sense of the word, or they'd mislead you about what it means. Keys 1/2/3 label the next open card.
Saves in this browser; Export when done.</p>
{"".join(cards)}
<p class="powered">Powered By GIPHY</p>
</div><div class="bar"><span id="count"></span><button id="export">Export giphy-fit-labels.json</button></div>
<script>
const K = 'retain-giphy-fit'; let L = {{}};
try {{ L = JSON.parse(localStorage.getItem(K) || '{{}}'); }} catch (e) {{}}
const save = () => {{ try {{ localStorage.setItem(K, JSON.stringify(L)); }} catch (e) {{}} }};
const cards = [...document.querySelectorAll('.card')].filter(c => c.dataset.n !== '0');
function paint() {{
  cards.forEach(c => {{ const v = L[c.dataset.key]; c.classList.toggle('done', !!v);
    c.querySelectorAll('button').forEach(b => b.classList.toggle('on', b.dataset.v === v)); }});
  document.getElementById('count').textContent = Object.keys(L).length + ' / ' + cards.length + ' labelled';
}}
cards.forEach(c => c.querySelectorAll('button').forEach(b => b.onclick = () => {{ L[c.dataset.key] = b.dataset.v; save(); paint(); }}));
document.addEventListener('keydown', e => {{
  const v = {{'1':'helps','2':'loose','3':'wrong'}}[e.key]; if (!v) return;
  const c = cards.find(c => !L[c.dataset.key]); if (!c) return;
  L[c.dataset.key] = v; save(); paint(); c.scrollIntoView({{block: 'center'}});
}});
document.getElementById('export').onclick = () => {{
  const blob = new Blob([JSON.stringify({{labels: L, none: {empty}}}, null, 1)], {{type: 'application/json'}});
  const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = 'giphy-fit-labels.json'; a.click();
}};
paint();
</script></body></html>""")


def report() -> None:
    d = json.loads(LABELS.read_text())
    labels, none = d["labels"], d["none"]
    n = len(labels) + len(none)
    counts = {v: sum(1 for x in labels.values() if x == v) for v in VERDICTS}
    counts["none"] = len(none)
    print(f"n = {n} words")
    for k, c in counts.items():
        print(f"  {k:6} {c:3}  {c / n:5.0%}")
    ok = counts["helps"] / n >= BAR["helps"] and counts["wrong"] / n <= BAR["wrong"]
    print(f"bar (≥{BAR['helps']:.0%} helps, ≤{BAR['wrong']:.0%} wrong): {'PASS' if ok else 'FAIL'}")
    for v in ("wrong", "helps"):
        print(f"{v}: {', '.join(sorted(w for w, x in labels.items() if x == v)) or '-'}")


def main() -> None:
    if sys.argv[1:] == ["report"]:
        return report()
    key = load_env().get("GIPHY_API_KEY_SPIKE")   # the "Other" platform key; GIPHY_API_KEY is the app's iOS key
    if not key:
        sys.exit("GIPHY_API_KEY_SPIKE missing from .env.local")
    words = founder_words()
    results = []
    for word, meaning in words:
        results.append((word, meaning, search(key, word)))
        time.sleep(0.2)
    write_page(results)
    print(f"{len(words)} words searched, {sum(1 for r in results if not r[2])} with no results → {PAGE}")


if __name__ == "__main__":
    main()
