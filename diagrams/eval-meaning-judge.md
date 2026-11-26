# Eval: meaning judge

**Tests:** the meaning JUDGE in [flow-use-it-or-explain-it.md](flow-use-it-or-explain-it.md): right / close /
wrong for what a user says a word means. Runs while building, never on a user's request. PRD D78 (D55: every model
step has an eval; D54: every choice step is also run on Jev). Code: `src/evals/meanings.py`.

```mermaid
flowchart TD
    subgraph SET["Test set: 117 answers on 30 words · data/evals/golden/meanings.json · append-only"]
        direction TB
        R["right: paraphrase, synonym, example situation,<br/>another sense, misspelled, defined with the word"]
        C["close: the gist without what makes the word itself"]
        X["wrong: lookalike word, opposite, vague, junk, not English"]
    end
    SET --> RUN
    REG["Candidates: Jev (choice), Gemma, Flash-Lite"] --> RUN
    RUN["Judge every answer<br/>python src/evals meanings judge &lt;model&gt;"] --> DB[("Verdicts<br/>data/evals.db")]
    LAB["Founder's blind labels<br/>python src/evals meanings page → import"] -.-> SC
    DB --> SC["Scored on: let through (close/wrong called right, the costly error) ·<br/>rejected (right called wrong) · per category · $ · seconds"]
    SC --> PIPE["Production's shape: English check → routing (answers that are sentences leave) →<br/>Jev ✓ at 0.9 → Gemma for the rest<br/>python src/evals meanings report"]
```

## Where it stands (2026-11-25)

n=116 answers reach the meaning judge (1 is routed to the sentence judge). Pipeline: **94% accurate, 2% let
through, 2% rejected**; Jev alone decides 17% (0% let through at 0.9). All 10 "X means …" answers judged right.
All 117 answers still rest on Claude's labels: the founder's blind labelling comes before the numbers are trusted.
The judge prompt was tightened once on this same set (lookalikes graded close), so the numbers lean optimistic.
