# Points: how XP is worked out, and where the currency will go

Decision: PRD D76 (2026-11-17). Research: `docs/points-research.md`. Built 2026-11-21:
`src/service/points.py`, `GET /v1/points`, `PointsChip` and `ProfileView` (`ios/RetAIn/App/ProfileView.swift`).
Service design: `docs/architecture.md`, "Points: XP".

XP is never stored. It's worked out from the facts D74 already keeps every time the app asks, so changing a
number in the `XP` table rescores all history. The currency (later) is the opposite: amounts written once into
a ledger and never recomputed.

```mermaid
flowchart TD
    subgraph Facts["Facts already stored (D74)"]
        PA[("practice_attempts<br/>fill tries · sentences · explanations")]
        HG[("hangman_games")]
        EV[("events: open<br/>a piece read 10 s")]
    end

    PA --> F["Fill-in: a word's first try + any hint<br/>12 clean · 7 hint · 5 wrong · 3 both<br/>nothing until solved"]
    PA --> W["Use it or explain it (D78): the word's first answer of the day<br/>sentence, no hint: 15 · 9 · 2<br/>explanation: 10 · 6 · 2 · sentence after a hint: 10 · 6 · 2"]
    HG --> H["Hangman: the word's first game<br/>6 − 1 per wrong letter − 2 hint, ≥ 0"]
    F --> HV["Per exercise per day:<br/>words 1–5 full, from the 6th half"]
    W --> HV
    H --> HV
    EV --> RD["Read: +5 once per piece, ever"]
    PA --> DY["Daily bonus: +10 per streak day<br/>(first read or answer)"]
    EV --> DY
    HV --> SUM{{"XP per day<br/>worked out on request"}}
    RD --> SUM
    DY --> SUM

    SUM --> API["GET /v1/points · and in every<br/>fill / write / hangman reply<br/>today · best day · week · all-time"]
    API --> CH["Practice: '27 XP · best 96'<br/>+N for 2 s after an answer"]
    API --> PR["Profile tab: today · best day ·<br/>this week · all time · streak"]
    CH -- tap --> PR

    subgraph Later["Later (designed, not built)"]
        LG[("ledger: signed amounts,<br/>frozen when written,<br/>unique source key")]
        SP["Spend: streak save, unlocks<br/>(a saved day = its own fact)"]
        LB["Leaderboards: weekly + all-time,<br/>ranked on XP"]
    end
    PA -. "same transaction as the answer" .-> LG
    LG --> SP
    SUM -. "once other users exist" .-> LB
```

## Rules (D76)

- **Once per word, per exercise, per day, on the first try**, like the schedule. A re-sent answer adds nothing.
- **Halving** keeps practice volume from farming XP without splitting words into "due" and "not due" (D66).
- **Nothing** for opening the app, saving or retaining a word, watching clips, or a word moving up a box (the
  box isn't shown to users). No comeback bonus.

## Why this shape

- **Score derived, currency ledgered:** a score that buys nothing can be rescored freely (event-sourcing
  projections); money-like balances are append-only ledgers with frozen amounts and idempotency keys (Square
  Books, Modern Treasury, Nakama wallets).
- **Score and currency kept apart:** spending must not lower the leaderboard number (Duolingo: XP ranks, gems buy).
- **Scored on the server:** the phone never posts a score, so leaderboards can't be faked from the phone
  (PlayFab's guidance; Game Center's phone-posted scores show the risk).
