"""TypeSafe's Jev (D54): typed answers with probabilities, never text. POST /v1/systemone,
charged per input token, output free (docs.typesafe.ai/api, /models — read 2026-10-04).
Shared by the service and the evals, so an eval tests the call that ships."""
import hashlib
import json
import os
import time
import urllib.error
import urllib.request

URL = "https://api.typesafe.ai/v1/systemone"
MODEL = os.environ.get("RETAIN_JEV_MODEL", "jev-1.13.0")  # pinned: thresholds are tuned per version
PRICE_IN = 0.042  # $ per million input tokens; output free


def ask(state, questions: dict, key: str = None, model: str = None, tries: int = 3) -> dict:
    """state + {id: question} → {"answers", "model", "tokens_in", "ms"}. Retries 429 / 529."""
    key = key or os.environ.get("TYPESAFE_API_KEY", "")
    body = json.dumps({"model": model or MODEL, "state": state, "questions": questions}).encode()
    t0 = time.time()
    for attempt in range(tries):
        req = urllib.request.Request(URL, data=body, headers={
            "Authorization": f"Bearer {key}", "Content-Type": "application/json", "User-Agent": "retain"})
        try:
            with urllib.request.urlopen(req, timeout=20) as r:
                d = json.loads(r.read())
            break
        except urllib.error.HTTPError as exc:
            if attempt == tries - 1 or exc.code not in (429, 529) and exc.code < 500:
                raise
            time.sleep(1.5 * 2 ** attempt)
    return {"answers": d["answers"], "model": d.get("model"), "tokens_in": d["usage"]["input_tokens"],
            "ms": int((time.time() - t0) * 1000)}


def cost(tokens_in: int) -> float:
    return tokens_in / 1e6 * PRICE_IN


# The sentence judge's verdict question (flow-use-it-or-explain-it; eval-sentence-judge tests exactly this).
VERDICT_CRITERIA = {
    "natural": ("A careful native writer could have written this as is: the word has the right sense, a "
                "natural pairing with the words around it, a fitting tone and slant, and correct grammar."),
    "could-be-better": ("The word's meaning is right, but the phrasing is stiff, the tone is off for the "
                        "context, or a native writer would usually put it differently."),
    "wrong": ("The word is misused: wrong meaning, an unnatural pairing, the wrong positive/negative slant, "
              "or wrong form or grammar. Someone copying this sentence would learn wrong usage."),
}
VERDICT_Q = "How well is `word` (meaning: `definition`) used in `sentence`?"


def verdict_question() -> dict:
    return {"type": "choice", "instructions": VERDICT_Q, "criteria": VERDICT_CRITERIA}


def p_natural(word: str, definition: str, sentence: str) -> tuple:
    """Jev's probability that the sentence uses the word naturally → (p, call row for `calls`)."""
    q = verdict_question()
    out = ask({"word": word, "definition": definition, "sentence": sentence}, {"verdict": q})
    probs = out["answers"]["verdict"]["probabilities"]
    sha = hashlib.sha1(json.dumps(q, sort_keys=True).encode()).hexdigest()[:12]  # which question wording
    row = ("judge-jev", out["model"] or MODEL, out["tokens_in"], 0, out["ms"], cost(out["tokens_in"]),
           None, json.dumps(probs), sha)
    return probs["natural"], row


# The meaning judge's question (D78, flow-use-it-or-explain-it; eval-meaning-judge tests exactly this).
MEANING_CRITERIA = {
    "right": ("The answer captures one of the word's meanings in `meanings`, including what sets the word apart "
              "from a plainer near-synonym. A paraphrase, an accurate synonym or an example situation all count; "
              "spelling and grammar do not matter."),
    "close": ("The general area is right, but the part that makes this word itself is missing: the answer would "
              "fit a plainer word just as well."),
    "wrong": ("The answer describes a different meaning (often a similar-looking word), the opposite, something "
              "too vague to show the meaning, is not in English, or is not an attempt."),
}
MEANING_Q = "Does `answer` show that the writer knows what `word` means (its meanings: `meanings`)?"


def meaning_question() -> dict:
    return {"type": "choice", "instructions": MEANING_Q, "criteria": MEANING_CRITERIA}


# D96: the "did they mean…?" question for a word Wiktionary doesn't have (eval-spelling tests exactly this).
# One option per candidate (from dictionary.near_misses), plus "real" and "unknown".
SPELLING_Q = "A learner typed `typed` to save it as a word to learn. What did they mean?"


def spelling_question(candidates: list) -> dict:
    criteria = {c: f"They meant the English word `{c}` and mistyped it." for c in candidates}
    criteria["real"] = ("`typed` is itself a real English word or established expression (a new word, slang, "
                        "informal usage or a multi-word expression) that a native speaker would recognise.")
    criteria["unknown"] = ("Random letters, a word from another language, or a typo that can't be tied with "
                           "confidence to one of the listed words.")
    return {"type": "choice", "instructions": SPELLING_Q, "criteria": criteria}


def p_right(word: str, meanings: list, answer: str) -> tuple:
    """Jev's probability that the answer shows the word's meaning → (p, call row for `calls`)."""
    q = meaning_question()
    out = ask({"word": word, "meanings": meanings, "answer": answer}, {"verdict": q})
    probs = out["answers"]["verdict"]["probabilities"]
    sha = hashlib.sha1(json.dumps(q, sort_keys=True).encode()).hexdigest()[:12]
    row = ("meaning-jev", out["model"] or MODEL, out["tokens_in"], 0, out["ms"], cost(out["tokens_in"]),
           None, json.dumps(probs), sha)
    return probs["right"], row
