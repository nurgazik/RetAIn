# Eval: spelling judge ("did they mean…?")

**Tests:** the "did they mean…?" judge in [flow-save-a-word.md](flow-save-a-word.md): for a word Wiktionary doesn't
have, pick one of up to five real dictionary words spelled like it (a misspelling: save that word), "real" (the AI
writes its card) or "unknown" (Unverified). Runs while building, never on a user's request. PRD D96 (D55: every
model step has an eval; D54: every choice step is also run on Jev). Code: `src/evals/spelling.py`; production's
prompt `dictionary.SPELLING_SYSTEM` and Jev question `typesafe.spelling_question` (what ships is what's tested).

```mermaid
flowchart TD
    subgraph SET["Test set: 174 words · data/evals/golden/spelling.json · frozen (v1)"]
        direction TB
        J["134 judged (not in Wiktionary): misspellings 1 or 2 letters off, hard (another word is closer),<br/>intended word not suggested → unknown, gibberish, foreign, real coinages"]
        K["40 decided by code, checked by tests: Wiktionary's own misspellings, accepted spellings, typos that are real words"]
    end
    SET --> RUN
    CAND["Suggestions: dictionary.near_misses (2 edits, closest then most common), frozen per item"] --> SET
    REG["Candidates: Jev (choice + probability), Gemma 4 26B, Flash-Lite"] --> RUN
    RUN["Judge every judged word<br/>python src/evals spelling judge &lt;model&gt;"] --> DB[("Answers<br/>data/evals.db")]
    DB --> SC["Scored on: wrong corrections (saves a different word: the costly error) ·<br/>typos left unfixed · right per category · $ · seconds · Jev per threshold<br/>python src/evals spelling report"]
```

## Where it stands (2026-12-10)

Set drafted (Claude: realistic misspellings of advanced words + all 8 misspellings the founder saved); categories set
by code from the real dictionary. Answer key reviewed by Claude at the founder's request (7 items changed; `expect.also`
for equally right answers). First runs, 134 judged words, total ~$0.014:

| Option | Right | Wrong corrections | Typos left Unverified (of 78) | $/1k | p50 / p90 |
|---|---|---|---|---|---|
| Gemma + Jev agree, Jev ≥ 0.7 (proposed) | 90% | 1 | 8 | 0.04 | 0.5 / 0.9 s |
| Gemma + Jev agree, Jev ≥ 0.5 | 91% | 5 | 2 | 0.04 | 0.5 / 0.9 s |
| Gemma 4 26B alone | 90% | 8 | 1 | 0.02 | 0.5 / 0.9 s |
| Jev 1.13 alone, ≥ 0.7 | 87% | 3 | 7 | 0.02 | 0.1 s |
| Flash-Lite alone | 85% | 10 | 0 (1 failed) | 0.06 | 1.3 / 2.8 s |

Caveats: 78 fixable typos ranks the options, but a difference of 2–3 errors is noise. Some drafted "gibberish"
(*drindle*, *snorgle*, *zibbet*) sits one letter from a real word, so every model "corrected" it: wrong-correction
counts lean pessimistic. Gemma calls 4 of 15 foreign words "real" (*fernweh*); Jev can't tell coinages from nonsense.
**Founder's pick (2026-12-10): Gemma + Jev must agree, Jev ≥ 0.7; live the same day** (`dictionary.JEV_SURE`).

Suggestion search measured before the set (n=241 generated typos on 50 golden words): the intended word is first 83%
of the time and in the top 5 94%; on the founder's 8 real typos, first 7 times (*impervias*: *imperial* first,
*impervious* second).
