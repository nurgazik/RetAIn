# User flow: today's practice (the daily session)

**Status: built 2026-12-05; one exercise alone added back and the order made least-done-first 2026-12-12; tab laid out as goal → Mixed practice → Or pick one, same day; the goal became 5 of each 2026-12-14** (PRD D85, D86, D98, D99, D101; backlog UX-33, UX-36): `ios/RetAIn/App/PracticeView.swift` (`DailySession`, the
session screen and end screen). No server change, no model calls of its own: each card is one of the existing
exercises ([fill-in](flow-fill-in-the-word.md), [hangman](flow-hangman.md), [use it or explain it](flow-use-it-or-explain-it.md)).

```mermaid
flowchart TD
    O([You open Practice]) --> CARD["Today's shuffle card (D98, D101)<br/>goal = 5 of each exercise, or what one has if less<br/>done = each exercise's answers up to its 5<br/>today's XP · best-day medal"]:::code
    CARD -- "done < goal" --> START([Start / Continue])
    CARD -- "done ≥ goal" --> KG([Done for today ✓ · Keep going])
    O --> ONE([Or pick one: a tile per exercise, its share as a highlighter stroke out of its 5;<br/>a tick once its 5 are in (D101)])
    ONE --> SOLO["That exercise's words, rounds of 5,<br/>Round done · Next round / Back to Practice (D79)"]:::code
    SOLO -- "its first 5 count toward the goal; past them, free practice" --> CARD
    START --> PICK{"Code: the exercise with the shortest stroke (D99, D101)<br/>ties: fill-in → hangman → use it<br/>(alone, this cycles)"}:::code
    PICK -- "that exercise has a claimed word" --> EX([You answer one card])
    PICK -- "none claimed, more on the list" --> R["Server: claim the exercise's next round of 5 (D79)"] --> EX
    PICK -- "nothing left in any exercise" --> ALL([That's everything for today])
    EX --> N{"Code: where now?"}:::code
    N -- "the goal's last answer" --> END([Done for today, or A perfect day!<br/>exercises · words · XP today · back tomorrow<br/>Keep going / Finish])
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
  store), so leaving mid-session and coming back resumes at the same count and the same next exercise.
- **Each exercise keeps its own rounds (D79):** the session takes one word at a time from each exercise's claimed
  round, so the three usually see different words; with few words they share, and every exercise still does a word
  at most once a day.
- **Two ways in (D98, amends D86):** this card first; below it, one card per exercise starts that exercise alone, in
  rounds of 5 with a checkpoint. Its first 5 count toward the same goal (D101), so filling all three that way shows
  this card as done with Keep going. The list of today's words stays removed (D86).
- **The session catches up (D99, amends D85's fixed cycle):** each card is the exercise with the fewest answers
  today, so after one exercise practised alone the session serves the other two until the counts are level.
- **XP only inside the goal (D101):** each exercise's first 5 words a day pay (at most 165); past them is free practice,
  Keep going included. A perfect day is every goal answer at its top score. Any answer keeps the streak (D74).
