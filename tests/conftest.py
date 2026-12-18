"""Service tests run against a temp SQLite file with the engine stubbed (no model calls)."""
import json
import os
import pathlib
import sys

import numpy as np
import pytest

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))

# Real rows from data/discover/labels-2026-12-11.json: 13 kept, 2 dropped (purportedly, platelet), 1 hand-excluded (puto).
DISCOVER_POOL = [
    {"word": w, "zipf": z, "verdict": v, "reason": "keep" if v == "keep" else "dropped", "meaning": m, "gloss": g}
    for w, z, v, m, g in [
        ("chide", 2.82, "keep", 1, "To admonish in blame; to reproach angrily."),
        ("countermand", 2.18, "keep", 1, "To revoke (a former command)."),
        ("bugbear", 2.3, "keep", 1, "An ongoing problem; a recurring obstacle or adversity."),
        ("godsend", 2.78, "keep", 1, "An instance of unexpected benefit or good fortune; a windfall."),
        ("morass", 2.36, "keep", 1, "A tract of soft, wet ground; a marsh; a fen."),
        ("vociferous", 2.45, "keep", 1, "Making or characterized by a noisy outcry; clamorous."),
        ("assail", 2.78, "keep", 1, "To attack with harsh words or violent force."),
        ("obstinate", 2.73, "keep", 1, "Stubbornly adhering to an opinion, purpose, or course."),
        ("conjecture", 3.47, "keep", 1, "A statement or an idea which is unproven, but is thought to be true; a guess."),
        ("erode", 3.62, "keep", 1, "To wear away by abrasion, corrosion, or chemical reaction."),
        ("plait", 2.76, "keep", 2, "A braid, as of hair or straw; a plat."),
        ("rebuke", 3.37, "keep", 2, "To criticise harshly; to reprove."),
        ("reprimand", 3.3, "keep", 1, "A severe, formal or official reproof."),
        ("purportedly", 2.99, "drop", 1, "As appears to be true or is stated or accepted to be."),
        ("platelet", 3.17, "drop", 1, "A small colorless disk-shaped particle found in the blood of mammals."),
        ("puto", 2.36, "keep", 1, "A rice cake made of boiled or steamed rice."),
    ]]

# Made-up themes for the taste order: words of one theme get near-identical vectors, every other word its own corner.
TASTE_THEMES = [{"chide", "rebuke", "reprimand", "assail", "admonish", "scold"}, {"morass", "bugbear", "marsh"}]
EMBED_CALLS = []


def _theme_vector(word):
    for i, theme in enumerate(TASTE_THEMES):
        if word in theme:
            v = np.array([1.0 if j == i else 0.0 for j in range(4)]) + 0.01 * (sorted(theme).index(word) + 1)
            return (v / np.linalg.norm(v)).astype(np.float32)
    return (np.array([0, 0, 1, 1]) / np.sqrt(2)).astype(np.float32)


@pytest.fixture()
def client(tmp_path, monkeypatch):
    monkeypatch.setenv("RETAIN_DB_PATH", str(tmp_path / "t.db"))
    monkeypatch.setenv("RETAIN_DEV_TOKEN", "dev-test")
    monkeypatch.setenv("RETAIN_SESSION_SECRET", "s" * 32)
    monkeypatch.setenv("RETAIN_DAILY_CAP", "3")
    monkeypatch.setenv("RETAIN_TZ", "America/Los_Angeles")
    pool = tmp_path / "labels-test.json"   # D97: a small discover pool (real labels), not the 6,000-word file
    pool.write_text(json.dumps({"meta": {"built": "2026-12-11"}, "words": DISCOVER_POOL}))
    monkeypatch.setenv("RETAIN_DISCOVER_POOL", str(pool))
    vecs = tmp_path / "vectors-test.npy"   # the taste order: made-up 4-d vectors, one cluster per theme (TASTE_THEMES)
    kept = [r["word"] for r in DISCOVER_POOL if r["verdict"] == "keep"]
    np.save(vecs, np.stack([_theme_vector(w) for w in kept]))
    vecs.with_suffix(".json").write_text(json.dumps({"model": "test/embed", "words": kept}))
    monkeypatch.setenv("RETAIN_DISCOVER_VECTORS", str(vecs))
    for m in [k for k in sys.modules if k == "service" or k.startswith("service.")]:
        del sys.modules[m]
    import service.engine as engine
    import service.app as app_mod
    import service.anatomy as anatomy_mod
    anatomy_mod._facts = {}   # D103: no Etymikon file in tests (tests/test_anatomy.py sets its own facts)

    def fake_generate_piece(con, item, wrapper, chosen, env, **kw):
        kw.get("progress", lambda p: None)("checking")
        engine.G.CALL_LOG.clear()
        engine.G.CALL_LOG.append(("generate", "gemini-3.1-flash-lite", 100, 50, 12))
        first = chosen[0] if chosen else "bolster"
        return {"title": item["title"] or "Untitled", "body": f"<p>We <mark>{first}</mark> it.</p>",
                "model": "gemini-3.1-flash-lite", "marks": 1, "words_used": [first], "word_count": 3,
                "qc_rejected": [], "invented_numbers": [], "attempts": 1, "invented_unmarked": []}

    monkeypatch.setattr(engine.G, "generate_piece", fake_generate_piece)
    import service.embed as embed   # never the real embeddings API: a word's vector is its theme's

    def fake_embed(texts, model, key, tries=4):
        EMBED_CALLS.append(list(texts))
        return np.stack([_theme_vector(t.split(":")[0]) for t in texts]), {"tokens": 5 * len(texts),
                                                                            "usd": 5e-8 * len(texts), "ms": 7, "host": "test"}

    EMBED_CALLS.clear()
    monkeypatch.setattr(embed, "embed", fake_embed)
    from fastapi.testclient import TestClient
    with TestClient(app_mod.app) as c:
        c.headers["Authorization"] = "Bearer dev-test"
        yield c


TEXT = " ".join(["word"] * 40)
