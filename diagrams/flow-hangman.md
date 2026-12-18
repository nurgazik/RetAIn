# User flow: hangman (daily exercise)

**Status: built 2026-11-01** (PRD D69; backlog UX-22): `ios/RetAIn/App/HangmanView.swift` (the game, on the phone),
`src/service/practice.py` (`hangman_result`, `play_hangman`), table `hangman_games`. No model calls.

```mermaid
flowchart TD
    Q["Code: the one prioritised list (D66)<br/>its own rounds of 5, words no exercise has had today first (D79) · any word, any length<br/>its own shuffled order inside the round (D72)"]:::code --> S
    S([You see the word's tiles in stardust (D65)<br/>a clue card: its meaning, your note (blanked) (D102) · 6 lives as stars]) --> G([You tap a letter on the A–Z keys])
    S -.-> H([Stuck? Hint (−2 XP): the clue card adds the word's fill-in sentence,<br/>blanked · from the bank, no model])
    H -.-> G
    G --> C{"Phone: in the word?"}:::code
    C -- yes --> R["Every place it occurs condenses out of the dust"]:::code --> W{"Every letter shown?"}:::code
    C -- no --> M["The mist thickens · a star dims · the key goes flat (no shake, D88)"]:::code --> L{"6 wrong?"}:::code
    W -- no --> G
    L -- no --> G
    W -- yes --> WON([Won: the word in bold teal · tap it for its card])
    L -- yes --> LOST([Out of lives: the missing letters in red · tap for its card])
    WON --> P["POST /v1/practice/hangman with the whole guess log"]
    LOST --> P
    P --> V["Server: replay the log against the word (re-check),<br/>store the game in hangman_games · one game per word a day"]:::code
    V --> SC["Schedule: lost → a miss, top of tomorrow's list<br/>won → a clean pass, up one box like the others (D79)<br/>a word not due yet stays put"]:::code

    classDef code stroke:#718096,stroke-dasharray:4 3
```

- **No model, no eval.** The clue is the meaning and your note, from the start (D102, 2026-12-18; the note was part of
  the hint before); the hint adds the banked fill-in sentence (a word without one shows no hint button).
- **6 lives for every word** (classic hangman), not tied to length: long words are the easier ones, and fixed rules
  keep scores comparable for future leaderboards.
- **Exercises stay independent (D57):** a word can come up in hangman after fill-in or the sentence exercise, once
  the words nobody has had today run out (D79).
- **A won game moves the word up (D79, amends D69):** a word may meet only hangman today, so a win has to count; it
  earns less XP instead (won ≤ 6 vs 12–15, D76).
- - **Each exercise has its own rounds (D79):** when an exercise starts a round it claims up to 5 words: words no exercise has had today first, then the next words of the list, and only then words other exercises have had, in priority order. A word another exercise has claimed counts as had, answered or not. So exercise 2 doesn't start on exercise 1's words; with few learning words they end up sharing.
- **Order inside a round (D72):** each exercise visits the round's 5 words in its own shuffled order, fixed for the day (seeded by day, exercise and word), so one exercise doesn't give away the next word of another; rounds still come in priority order.
- **Stats come later from the raw log** (`hangman_games`: guesses in order, wrong count, hint, won, seconds):
  games per word, hardest words, hint rate, streaks, points.
- **Leaderboards between users** would need each guess checked on the server (a game run on the phone can be
  faked); the table stays the same.
