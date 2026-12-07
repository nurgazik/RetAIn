# User flow: see it in action → a word in film and TV clips

Decision: PRD D75 (2026-11-16, moved onto the word card 2026-11-17). Backlog UX-26.
Code: `ios/RetAIn/Shared/UI/WordCardView.swift` (the button), `ios/RetAIn/Shared/UI/PlayPhrase.swift` (link + browser).

```mermaid
flowchart TD
    W([Words list]) --> C
    P([Practice: a solved word]) --> C
    R([Reader: a highlighted word]) --> C
    C["<b>Word card</b><br/>… meanings …<br/>[ See it in action ]<br/>[ Mark as retained | Delete ]"]
    C -- See it in action --> E["Code: log a <b>watch</b> event<br/>(a look-up, tagged words · practice · reader)"]
    E --> S["Apple's in-app browser opens<br/>playphrase.me/#/search?q=&lt;word&gt;&language=en"]
    S --> PP([PlayPhrase plays its clips:<br/>many films and shows per word])
    PP -- Close --> C
    E -. never .-> X["schedule · streak · shown (D74)"]

    classDef code fill:#f4f4f4,stroke:#999,stroke-dasharray: 4 3
    class E code
```

## Tested by

No model step, so no eval (D55). Unit test `PlayPhraseTests` (the link's encoding) and the screen
test `WatchClipsScreenTests` (the button sits above Mark as retained · Delete, which split the width;
PlayPhrase loads; Close comes back to the card).

## Rules the diagram encodes

- **We link, PlayPhrase hosts.** RetAIn stores and plays no clips. PlayPhrase has no API, and
  building our own clip library would need film files and rights we don't have (D75).
- **Entertainment, not practice.** Opening clips never moves a word's schedule, makes a streak
  day or counts as "shown" (D74). It's logged only as a fact for later stats.
- **On every word card with status buttons**, learning or retained; not on the capture screen
  right after saving a word.
- **No reel.** The first build (2026-11-16) paged through words in a Practice reel; dropped
  2026-11-17 because each word still meant a trip to the browser and back. A reel of the clips
  themselves is parked in PRD Horizon 3.
- **Logins are separate.** The in-app browser doesn't share Safari's logins, so PlayPhrase
  premium is logged into once inside RetAIn.
