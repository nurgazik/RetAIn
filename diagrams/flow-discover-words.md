# User flow: discover words (swipe deck)

**Status: proposed 2026-12-11** (PRD D97; backlog UX-34, folds into UX-3). Not built. No model picks a word;
Retain uses the save-a-word flow ([flow-save-a-word.md](flow-save-a-word.md)), with its own models and evals.

```mermaid
flowchart TD
    E([You open the deck: on first run until you have 20 words, or any time later]) --> N
    N["GET /v1/discover/next: a few cards at a time"]:::code --> C1
    C1{"Community: words saved by ≥ 5 different users,<br/>not deleted, also in the pool, not seen by you"}:::code
    C1 -- some --> CARD
    C1 -- none --> C2{"Neighbours of your words:<br/>Wiktionary synonyms / related terms (D89, D92),<br/>in the pool, not seen by you"}:::code
    C2 -- some --> CARD
    C2 -- none --> C3["The pool at your level:<br/>the rarity band your words sit in,<br/>moved rarer when you mark many 'I know it'"]:::code --> CARD
    CARD([The word's card: meaning, pronunciation, example, similar words, origin<br/>community cards say 'Saved by N readers'])
    CARD -- swipe right --> R([Retain it])
    CARD -- swipe left --> S([Skip])
    CARD -- button --> K([I know it])
    R --> ADD["The add-word path (D95): saved at once, examples written after"]:::code
    R --> LOG
    S --> LOG
    K --> LOG
    LOG["POST /v1/discover/{word}: discover_seen<br/>(user, word, retained | skipped | known, day)<br/>a word you've seen never comes back"]:::code --> N

    POOL["Pool script (run by hand when Wiktionary is refreshed):<br/>local Wiktionary (D48) × wordfreq Zipf 2–4 (D90)<br/>dictionary forms with a definition · no names or word forms (D94)<br/>no archaic / obsolete / offensive / slang / misspelling tags"]:::code -.-> C1
    POOL -.-> C2
    POOL -.-> C3

    classDef code stroke:#718096,stroke-dasharray:4 3
```

- **No model, no new eval (D55).** Code builds the pool and ranks the cards. A model runs only after Retain,
  where it writes the examples (save-a-word).
- **Community from day one, falling through when empty.** It is one count over the `words` table we already have, so no new table.
  The pool filter keeps users' typos, slang and Unverified words (D96) out. Readers see counts, never who saved a word.
- **No daily cap (founder, D97).** Hoarding is a known risk: more learning words means fewer exposures for each one in a
  rewrite. Discouraging it is designed later (UX-35).
- **"I know it" is logged, not added to Words** (assistant default; the founder may change it). It is also the signal
  that moves the deck to rarer words.
