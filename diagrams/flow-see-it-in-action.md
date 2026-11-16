# User flow: see it in action → a word in film and TV clips

Decision: PRD D75 (2026-11-16). Backlog UX-26. Code: `ios/RetAIn/App/SeeItInActionView.swift`.

```mermaid
flowchart TD
    P([Practice tab:<br/>See it in action card]) --> L["Code: the reel's words<br/>today's practice words first (D66 order),<br/>then the other learning words A–Z<br/>(retained words left out)"]
    L --> R["<b>Reel</b>: one word per page<br/>word · first meaning · the user's note"]
    R -- swipe up --> R
    R -- Watch clips --> E["Code: log a <b>watch</b> event<br/>(a look-up, like opening the card)"]
    E --> S["Apple's in-app browser opens<br/>playphrase.me/#/search?q=&lt;word&gt;&language=en"]
    S --> PP([PlayPhrase plays its clips:<br/>many films and shows per word])
    PP -- Close --> R
    E -. never .-> X["schedule · streak · shown (D74)"]

    classDef code fill:#f4f4f4,stroke:#999,stroke-dasharray: 4 3
    class L,E code
```

## Tested by

No model step, so no eval (D55). Unit tests `SeeItInActionTests` (the link's encoding, the word
order) and the screen test `SeeItInActionScreenTests` (swipe to the next word, PlayPhrase loads,
Close comes back).

## Rules the diagram encodes

- **We link, PlayPhrase hosts.** RetAIn stores and plays no clips. PlayPhrase has no API, and
  building our own clip library would need film files and rights we don't have (D75).
- **Entertainment, not practice.** Opening clips never moves a word's schedule, makes a streak
  day or counts as "shown" (D74). It's logged only as a fact for later stats.
- **The reel pages through words, not clips.** An in-app browser can't be paged like Reels; a
  reel of the clips themselves is parked in PRD Horizon 3.
- **Logins are separate.** The in-app browser doesn't share Safari's logins, so PlayPhrase
  premium is logged into once inside RetAIn.
