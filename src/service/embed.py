"""Word embeddings for the discover deck's personal order (PRD D97): each word as a vector from "word: meaning", via
OpenRouter's embeddings endpoint (the key the engine already uses; no extra library). Vectors are L2-normalised, so
a dot product is the cosine similarity."""
import json
import time
import urllib.request

import numpy as np

URL = "https://openrouter.ai/api/v1/embeddings"
BATCH = 100


def text(word: str, gloss: str) -> str:
    """What is embedded for a word: the word and the meaning the deck shows."""
    return f"{word}: {gloss}"


def embed(texts: list, model: str, key: str, tries: int = 4) -> tuple:
    """→ (float32 matrix, one normalised row per text; usage: {tokens, usd, ms, host}). `usd` is what OpenRouter
    billed (its `usage.cost`), `host` who served the last batch."""
    rows, tokens, usd, host = [], 0, 0.0, None
    start = time.monotonic()
    for i in range(0, len(texts), BATCH):
        chunk = texts[i:i + BATCH]
        for attempt in range(tries):
            try:
                req = urllib.request.Request(URL, data=json.dumps({"model": model, "input": chunk}).encode(),
                                             headers={"Authorization": f"Bearer {key}", "Content-Type": "application/json"})
                with urllib.request.urlopen(req, timeout=60) as r:
                    body = json.load(r)
                data = sorted(body["data"], key=lambda d: d["index"])
                if len(data) != len(chunk):
                    raise ValueError(f"{len(data)} vectors for {len(chunk)} texts")
                rows += [d["embedding"] for d in data]
                usage = body.get("usage", {})
                tokens += usage.get("prompt_tokens", 0)
                usd += usage.get("cost") or 0.0
                host = body.get("provider") or host
                break
            except Exception:
                if attempt == tries - 1:
                    raise
                time.sleep(2 ** attempt)
    m = np.asarray(rows, dtype=np.float32)
    m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-12
    return m, {"tokens": tokens, "usd": usd, "ms": int((time.monotonic() - start) * 1000), "host": host}


def taste(pool: np.ndarray, profile: np.ndarray, k: int = 3) -> np.ndarray:
    """How close each pool word is to the reader's words: the mean of its k highest similarities to them. Not the
    distance to the profile's average: a reader's taste has several clusters, and their average sits between them."""
    if len(profile) == 0:
        return np.zeros(len(pool), dtype=np.float32)
    sims = pool @ profile.T
    k = min(k, sims.shape[1])
    return np.sort(np.partition(sims, -k, axis=1)[:, -k:], axis=1).mean(axis=1)
