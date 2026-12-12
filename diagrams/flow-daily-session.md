# User flow: today's practice (the daily session)

**Status: built 2026-12-05; one exercise alone added back 2026-12-12** (PRD D85, D86, D98; backlog UX-33, UX-36): `ios/RetAIn/App/PracticeView.swift` (`DailySession`, the
session screen and end screen). No server change, no model calls of its own: each card is one of the existing
exercises ([fill-in](flow-fill-in-the-word.md), [hangman](flow-hangman.md), [use it or explain it](flow-use-it-or-explain-it.md)).

```mermaid
flowchart TD
    O([You open Practice]) --> CARD["Today's practice card<br/>goal = 15, or everything available today if less<br/>done = exercises answered today (D85)"]:::code
    CARD -- "done < goal" --> START([Start / Continue])
    CARD -- "done ≥ goal" --> KG([Done for today ✓ · Keep going])
    O --> ONE([Or: a card under it, one exercise alone (D98)])
    ONE --> SOLO["That exercise's words, rounds of 5,<br/>Round done · Next round / Back to Practice (D79)"]:::code
    SOLO -- "each answer counts toward the same 15" --> CARD
    START --> PICK{"Code: next in the cycle<br/>fill-in → hangman → use it<br/>(position = done mod 3)"}:::code
    PICK -- "that exercise has a claimed word" --> EX([You answer one card])
    PICK -- "none claimed, more on the list" --> R["Server: claim the exercise's next round of 5 (D79)"] --> EX
    PICK -- "nothing left in any exercise" --> ALL([That's everything for today])
    EX --> N{"Code: where now?"}:::code
    N -- "the 15th answer" --> END([Done for today<br/>exercises · words · XP today · back tomorrow<br/>Keep going / Finish])
    N -- "a Keep-going cycle of 3 finished" --> LIGHT([+3 · Keep going / Finish])
    N -- otherwise --> PICK
    END -- Keep going --> PLUS["target = done + 3"]:::code --> PICK
    LIGHT -- Keep going --> PLUS
    KG --> PLUS
    END -- Finish --> CARD
    LIGHT -- Finish --> CARD

    classDef code stroke:#718096,stroke-dasharray:4 3
```

- **Nothing new is stored.** The count is today's answers on the set the phone already loads (D74's derive, don't
  store), so leaving mid-session and coming back resumes at the same count and cycle position.
- **Each exercise keeps its own rounds (D79):** the session takes one word at a time from each exercise's claimed
  round, so the three usually see different words; with few words they share, and every exercise still does a word
  at most once a day.
- **Two ways in (D98, amends D86):** this card first; below it, one card per exercise starts that exercise alone, in
  rounds of 5 with a checkpoint. Its answers count toward the same 15, so reaching 15 that way shows this card as done
  with Keep going. The list of today's words stays removed (D86).
- **Streak and XP unchanged** (D74, D76): any answer keeps the streak; the session is a separate daily win.
