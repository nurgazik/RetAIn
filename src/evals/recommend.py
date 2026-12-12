"""Discover-deck order eval (PRD D97; diagrams/flow-discover-words.md): does an embedding recommender guess a
reader's taste better than today's order?

Test (hidden words): a reader's words that are in the discover pool are split into 5 folds. For each fold, the other
four are the profile and the fold is hidden among the rest of the pool; each method ranks the whole pool (minus the
profile) and we measure where the hidden words land. A method that knows the reader ranks them near the top.
Proxy, stated: words a reader saved from their reading stand in for words they'd retain from the deck.

  .venv/bin/python src/evals recommend embed <openrouter-model>   embed the pool once (cached in data/discover/emb/)
  .venv/bin/python src/evals recommend run <user_id> [model ...]  the test; prints and saves a JSON report
"""
import json
import pathlib
import random
import sqlite3
import statistics
from datetime import date

import numpy as np

from service import embed as E
from service.config import DB_PATH, DISCOVER_POOL

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
EMB = ROOT / "data" / "discover" / "emb"
OUT = ROOT / "data" / "evals"
FOLDS, SEED = 5, 7
KS = (20, 100, 500)


def pool() -> list:
    data = json.loads(DISCOVER_POOL.read_text())
    return [r for r in data["words"] if r["verdict"] == "keep"]


def slug(model: str) -> str:
    return model.replace("/", "__")


def embed_pool(model: str) -> None:
    import os
    from service import engine  # noqa: F401  (loads .env.local into the environment)
    words = pool()
    m, usage = E.embed([E.text(r["word"], r["gloss"]) for r in words], model, os.environ["OPENROUTER_API_KEY"])
    tokens = usage["tokens"]
    EMB.mkdir(parents=True, exist_ok=True)
    np.save(EMB / f"{slug(model)}.npy", m)
    (EMB / f"{slug(model)}.json").write_text(json.dumps({"model": model, "words": [r["word"] for r in words],
                                                          "dims": m.shape[1], "tokens": tokens, "pool": DISCOVER_POOL.name}))
    print(f"{model}: {len(words):,} words × {m.shape[1]} dims, {tokens:,} tokens, ${usage['usd']:.4f}")


def _load(model: str) -> tuple:
    meta = json.loads((EMB / f"{slug(model)}.json").read_text())
    return np.load(EMB / f"{slug(model)}.npy"), meta["words"]


def _ranks(scores: np.ndarray, candidates: np.ndarray, hidden: set, words: list) -> list:
    """1-based rank of each hidden word among the candidates, best score first."""
    order = candidates[np.argsort(-scores[candidates], kind="stable")]
    pos = {words[i]: r for r, i in enumerate(order, 1)}
    return [pos[w] for w in hidden]


def run(user_id: str, models: list) -> dict:
    rows = pool()
    words = [r["word"] for r in rows]
    idx = {w: i for i, w in enumerate(words)}
    zipf = np.array([r["zipf"] for r in rows], dtype=np.float32)
    con = sqlite3.connect(f"file:{DB_PATH}?mode=ro", uri=True)
    mine = [w for (w,) in con.execute("SELECT word FROM words WHERE user_id=? AND status!='deleted' ORDER BY id", (user_id,))
            if w in idx]
    syn = {}
    for w, s in con.execute("SELECT w.word, s.synonyms FROM words w JOIN senses s ON s.lexicon_id=w.lexicon_id "
                            "WHERE w.user_id=? AND s.synonyms IS NOT NULL", (user_id,)):
        syn.setdefault(w, []).extend(x.lower() for x in json.loads(s))
    con.close()
    random.Random(SEED).shuffle(mine)
    folds = [mine[i::FOLDS] for i in range(FOLDS)]
    vecs = {m: _load(m) for m in models}
    for m, (_, mw) in vecs.items():
        assert mw == words, f"{m}: embedded for another pool build; re-run embed"

    methods = {"random": None, "rarity": None, "synonyms": None}
    for m in models:
        methods[f"taste · {m}"] = m
        methods[f"taste+rarity · {m}"] = m
    ranks = {name: [] for name in methods}
    for f, hidden in enumerate(folds):
        profile = [w for w in mine if w not in set(hidden)]
        pidx = np.array([idx[w] for w in profile])
        cand = np.array(sorted(set(range(len(words))) - set(pidx.tolist())))
        target = float(np.median(zipf[pidx]))
        rarity = -np.abs(zipf - target)
        nb = {s for w in profile for s in syn.get(w, [])}
        for name, model in methods.items():
            if name == "random":
                scores = np.random.default_rng(SEED + f).random(len(words)).astype(np.float32)
            elif name == "rarity":
                scores = rarity
            elif name == "synonyms":   # the deck's first order (before 2026-12-12): synonyms of the reader's words, then rarity
                scores = rarity + np.array([10.0 if w in nb else 0.0 for w in words], dtype=np.float32)
            else:
                pool_m = vecs[model][0]
                t = E.taste(pool_m, pool_m[pidx])
                scores = t if name.startswith("taste ·") else (t - t.mean()) / (t.std() + 1e-9) + rarity / (rarity.std() + 1e-9) * 0.5
            ranks[name] += _ranks(scores, cand, set(hidden), words)

    n_cand = len(words) - (len(mine) - len(mine) // FOLDS)
    report = {"date": date.today().isoformat(), "user": user_id, "pool": DISCOVER_POOL.name, "pool_size": len(words),
              "reader_words_in_pool": len(mine), "folds": FOLDS, "hidden_total": len(mine), "candidates_per_fold": n_cand,
              "methods": {}}
    for name, rs in ranks.items():
        report["methods"][name] = {f"recall@{k}": round(sum(r <= k for r in rs) / len(rs), 3) for k in KS} | {
            "median_rank": int(statistics.median(rs)), "median_percentile": round(statistics.median(rs) / n_cand * 100, 1)}
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / f"recommend-{report['date']}.json").write_text(json.dumps(report, indent=1))
    print(f"n = {len(mine)} hidden words (5 folds of ~{len(mine) // FOLDS}) among ~{n_cand:,} candidates each")
    print(f"{'method':<52} " + " ".join(f"{'r@' + str(k):>7}" for k in KS) + "  median rank (pct)")
    for name, r in sorted(report["methods"].items(), key=lambda kv: -kv[1]["recall@100"]):
        print(f"{name:<52} " + " ".join(f"{r[f'recall@{k}']:>7.1%}" for k in KS) + f"  {r['median_rank']:>6} ({r['median_percentile']}%)")
    return report
