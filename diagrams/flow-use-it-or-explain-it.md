# User flow: use it or explain it (daily exercise)

**Status: built 2026-11-25** (PRD D78; was "write a sentence", D53/D56, built 2026-10-04; any order, D57: the user
picks this exercise on the Practice chooser, first in the list, and may skip it; backlog UX-16, UX-28):
`src/service/practice.py` (`answer_kind`, `judge_sentence`, `judge_meaning`), `POST /v1/practice/write`,
`ios/RetAIn/App/PracticeView.swift` (`writeCard`).

```mermaid
flowchart TD
    A["Code: today's word<br/>(its own rounds, words no exercise has had today first, D79;<br/>shuffled inside the round, D72)"]:::code --> W([You see the word alone<br/>“Use it in a sentence, or explain what it means”])
    W --> H1{You open a hint?}
    H1 -- "Show meaning" --> M(["The meaning appears;<br/>“or explain what it means” is struck through"])
    M --> H2{"You open your note?<br/>(only if the word has one)"}
    H2 --> B
    H1 -- no --> B([You type or dictate an answer])
    B --> EN{"Code: English?<br/>(every letter Latin script)"}:::code
    EN -- no --> R1(["“Answer in English.” · nothing recorded"])
    EN -- yes --> K{"Code: what is it?<br/>uses the word and isn't “X means …” → a sentence<br/>otherwise → an explanation"}:::code
    K -- "explanation after a hint" --> R2(["“Use the word in a sentence” · your text stays"])
    K -- sentence --> J["<b>JEV</b> · choice of three<br/>how sure is it the sentence is natural?"]:::gate
    J -- "P(natural) ≥ 0.9" --> OK(["✓ Natural · ~0.2 s"])
    J -- "less sure, or Jev down" --> F["<b>GEMMA</b> · sees every meaning on the card (D67)<br/>polishes grammar, judges meaning + usage (D68)<br/>verdict · reason · Polished / Try"]:::writer
    K -- "explanation (no hint)" --> JM["<b>JEV</b> · choice of three<br/>how sure is it the answer is right?"]:::gate
    JM -- "P(right) ≥ 0.9" --> OKM(["✓ Right · ~0.1 s"])
    JM -- "less sure, or Jev down" --> FM["<b>GEMMA</b> · sees every meaning on the card<br/>right / close / wrong + one-line reason"]:::writer
    OK --> S
    F --> S
    OKM --> S
    FM --> S
    S["Code: record it (kind write or meaning, which hint) ·<br/>schedule: right/natural → up a box · close/could be better → same box · wrong → box 0 ·<br/>XP: first answer of the day per word"]:::code --> SHOW(["You see the verdict, why, every meaning, then your note"])

    classDef writer stroke:#2b6cb0,stroke-width:3px
    classDef gate stroke:#c05621,stroke-width:3px
    classDef code stroke:#718096,stroke-dasharray:4 3
```

**Legend:** blue = a model writes text · orange = a model chooses from fixed answers · dashed
grey = plain code, no model.

## XP (D78, on top of D76's rules)

| Answer | Right / natural | Close / could be better | Wrong |
|---|---|---|---|
| Sentence, no hint (recall + use) | 15 | 9 | 2 |
| Explanation (recall; only possible with no hint) | 10 | 6 | 2 |
| Sentence after a hint (use; the meaning was shown) | 10 | 6 | 2 |

## Tested by

| Step | Eval |
|---|---|
| Sentence judge | [eval-sentence-judge.md](eval-sentence-judge.md) |
| Feedback writer | [eval-sentence-feedback.md](eval-sentence-feedback.md) |
| Meaning judge (Jev gate + Gemma) | [eval-meaning-judge.md](eval-meaning-judge.md) |
| Sentence or explanation? | code: `answer_kind`, unit-tested in `tests/test_practice.py` |

## Why

- **One card, the user chooses how to show they know the word** (founder 2026-11-25). Starting from the word
  alone trains meaning recall, the skill reading needs and the one that fades (Webb et al. 2020). A sentence pays
  more because it proves recall and use; that keeps a nudge toward sentences without forcing them.
- **After the meaning hint, explaining it would be copying**, so only a sentence counts; the struck-through
  prompt and "After this, only a sentence counts" under the button say so before and after.
- **Code decides sentence vs explanation, not a model.** "Uses the word" is already checked in code; a definition
  that opens with the word ("squander means …") is an explanation, so it can't earn a sentence's XP.
- **English is checked in code**: the eval found every model accepted Russian answers.
- **Each exercise has its own rounds (D79):** when an exercise starts a round it claims up to 5 words: words no exercise has had today first, then the next words of the list, and only then words other exercises have had, in priority order. A word another exercise has claimed counts as had, answered or not. So exercise 2 doesn't start on exercise 1's words; with few learning words they end up sharing.
- **Order inside a round (D72)** and **no arguing with a verdict** (2026-10-04) as before.
