# User flow: discover words (swipe deck)

**Status: built 2026-12-11, taste and horizon mix and Skip for now 2026-12-12; on the founder's phone 2026-12-12** (PRD D97; backlog UX-34, folds into UX-3): `src/service/discover.py`,
`GET /v1/discover/next`, `POST /v1/discover/{word}`, tables `discover_pool`, `discover_seen` and `word_vectors`; pool in `data/discover/`; app `ios/RetAIn/App/ExploreView.swift`. No model picks a word;
Retain uses the save-a-word flow ([flow-save-a-word.md](flow-save-a-word.md)), with its own models and evals.

```mermaid
flowchart TD
    E([You tap Explore words in the Words tab, under Add new word<br/>(no first-run gate yet: onboarding later, UX-3)]) --> N
    N["GET /v1/discover/next: a few cards at a time"]:::code --> C1
    C1{"Community: words saved by ≥ 5 different users,<br/>not deleted, also in the pool, not seen by you"}:::code
    C1 -- some --> CARD
    C1 -- "the rest of the batch" --> MIX{"Alternate 1:1 (first ~100 swipes; then set from retain rates)"}:::code
    MIX --> C2["Taste: pool words most like yours<br/>(BGE vectors: each word's 3 nearest of yours + closeness to your level)<br/>one card per word of yours, no near-twins (cosine ≥ 0.75)"]:::code --> CARD
    MIX --> C3["Horizon: the pool at your level, any theme<br/>(the rarity your words sit in, moved rarer by 'I know it')"]:::code --> CARD
    CARD([The word's card: meaning, pronunciation, example, similar words, origin<br/>community: 'Saved by N readers' · taste: 'Because you retain X'])
    CARD -- swipe right --> R([Retain it])
    CARD -- swipe left --> S([Skip for now])
    CARD -- full-width button --> K([I know it])
    R --> ADD["The add-word path (D95): saved at once, examples written after"]:::code
    R --> LOG
    S --> LOG
    K --> LOG
    LOG["POST /v1/discover/{word}: discover_seen<br/>(user, word, retained | skipped | known, source, day, skips)<br/>retained / known: never back · skipped: back after 30 days, gone at the 2nd skip"]:::code --> N

    POOL["Pool, built once (2026-12-11): code picks 30,450 candidates<br/>(Wiktionary × wordfreq Zipf 2–4, no names, forms, offensive senses),<br/>Claude agents label keep/drop + the meaning to show (founder-approved rubric)<br/>→ 6,471 words, loaded into discover_pool at startup"]:::code -.-> C1
    POOL -.-> C2
    POOL -.-> C3

    classDef code stroke:#718096,stroke-dasharray:4 3
```

- **No generative model when the deck runs** (only BGE embeddings, once per word of yours outside the pool; eval: `src/evals recommend`). The pool was labelled once by Claude agents (a one-off curation, checked by a
  founder review of 50 and an Opus re-check of 300: 93% agreement), so D55's per-step eval doesn't apply. A model runs
  only after Retain, where it writes the examples (save-a-word).
- **Community from day one, falling through when empty.** It is one count over the `words` table we already have, so no new table.
  The pool filter keeps users' typos, slang and Unverified words (D96) out. Readers see counts, never who saved a word.
- **No daily cap (founder, D97).** Hoarding is a known risk: more learning words means fewer exposures for each one in a
  rewrite. Discouraging it is designed later (UX-35).
- **Taste and horizon, 1:1 (founder 2026-12-12).** Taste plays to what you already save; horizon widens your range.
  Each swipe is stored with its source, so after ~100 swipes `python -m src.service.discover mix <user>` shows the
  retain rate of each and the lasting ratio is set from it. One embedding call per new word of yours outside the pool
  (~$0.0000001 a word, cached in `word_vectors`, logged in `calls` as `discover-embed`); if it fails, the deck still deals (those words just don't shape taste yet).
- **Skip for now (founder 2026-12-12).** The left swipe is the reversible verdict: a skipped word can be dealt again
  after 30 days, only if it still ranks, and a second skip retires it. I know it and Retain it are final.
- **"I know it" is logged, not added to Words** (assistant default; the founder may change it). It is also the signal
  that moves the deck to rarer words.
