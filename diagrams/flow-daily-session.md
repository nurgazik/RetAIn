# User flow: today's practice (the daily session)

**Status: built 2026-12-05** (PRD D85; backlog UX-33): `ios/RetAIn/App/PracticeView.swift` (`DailySession`, the
session screen and end screen). No server change, no model calls of its own: each card is one of the existing
exercises ([fill-in](flow-fill-in-the-word.md), [hangman](flow-hangman.md), [use it or explain it](flow-use-it-or-explain-it.md)).

```mermaid
flowchart TD
    O([You open Practice]) --> CARD["Today's practice card<br/>goal = 15, or everything available today if less<br/>done = exercises answered today, any way (D85)"]:::code
    CARD -- "done < goal" --> START([Start / Continue])
    CARD -- "done ≥ goal" --> KG([Done for today ✓ · Keep going])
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
- **The single exercises stay** under "Practise one exercise" with their rounds of 5 and the "Round done"
  checkpoint (D57); answers there count toward the 15 too.
- **Streak and XP unchanged** (D74, D76): any answer keeps the streak; the session is a separate daily win.
