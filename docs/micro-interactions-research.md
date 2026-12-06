# Micro-interactions: research and proposed motion system

Research for D87 (minimal UI with crafted micro-interactions; no mascot or characters; XP and streak only; sound off
by default). Done 2026-12-05 by two parallel passes: how admired apps handle the moments, and Apple's guidance with
what SwiftUI and the libraries can do. Quotes marked ✔ were checked on the page. Labels as in the other research
docs: **primary** (the company's or designer's own words, Apple docs), **secondary** (third-party teardown),
**unverified** (memory or observation, not checked).

---

## 1. The one rule every source agrees on

**The more often a moment happens, the less motion it gets.** Frequent feedback is small, instant and tied to its
cause. Expressive motion is kept for rare moments chosen on purpose.

- ✔ Family (crypto wallet), Benji Taylor: *"Delight tends to increase as the frequency of feature usage decreases."*
  *"Mastering delight is mastering selective emphasis."* (benji.org/family-values) *Primary.*
- ✔ Apple HIG, Motion: *"Generally avoid adding motion to UI interactions that occur frequently."* Feedback
  animations brief and precise; motion optional and never the only signal; let people cancel motion. (Read from the
  HIG's data by one pass and quoted identically by the other; the rendered page needs JavaScript.) *Primary.*
- Emil Kowalski: UI animation usually under 300 ms, ease-out, *"consider how often the user will see it"*,
  never animate keyboard-initiated actions; press scale 0.95–0.98, never scale from 0.
  (emilkowal.ski/ui/great-animations) *Primary.*
- Rauno Freiberg: light feedback can fire during a gesture; committing actions on release; frequent animation
  becomes *"cognitive burden"*; motion shows where things come from. (rauno.me/craft/interaction-design) *Primary.*

## 2. Apple's guidance (primary)

**Springs** (WWDC23 "Animate with springs"; WWDC18 "Designing Fluid Interfaces"):
- Describe a spring by duration and bounce. *"When you're not sure, use bounce 0."* About 0.15 is brisk, about 0.3
  bouncy; be cautious above about 0.4.
- Bounce belongs at the end of a gesture or where it should feel playful. A spring keeps its velocity when interrupted,
  so springs never need finishing before the next input.
- Respond to touch instantly (highlight on touch-down, confirm on touch-up).

**Haptics** (HIG Playing haptics; WWDC19 "Designing Audio-Haptic Experiences"):
- Use each system type only for its meaning: success, warning, error for outcomes; impact for collisions (soft = a
  view snapping into place); selection while a value changes.
- Pair every haptic with a visual on the same frame; a late haptic feels *"clearly broken"*.
- *"Avoid overusing haptics… the best haptic experience is one people may not be conscious of, but miss when it's
  turned off."* Apple Pay's confirmation is two simple taps.
- Principles: causality (obvious cause), harmony (feels the way it looks), utility (don't add it because you can).

**Feedback**: *"People typically expect their action to succeed, they only need to know when it doesn't."*

**Reduce Motion**: replace movement with fades, tighten springs, no z-axis depth, no zoom.

**Sound**: optional UI sounds use the Ambient audio category (follows the silent switch, mixes with other audio);
never carry information by sound alone. "Off by default" is our choice (D87), consistent with the guidance.

## 3. What admired apps do

| App | Moment | What happens | Source |
|---|---|---|---|
| Duolingo | Right / wrong | A coloured bottom panel slides up with the answer; the sentence itself doesn't animate; on a miss, no shake, the right answer is shown | panel: primary (blog); details: secondary/unverified |
| Duolingo | Progress bar | Fill eases about 300 ms; nudges forward even on a miss; changes colour after several right in a row | secondary/unverified |
| Duolingo | Lesson complete | Tiles (XP, accuracy, time) appear one after another; numbers count up | secondary |
| Duolingo | Buttons | Darker bottom edge; the face drops onto it on press (RetAIn's chunky buttons already do this, D70) | secondary |
| Brilliant | Streak | Animation timed to the number ticking up | primary (Rive's case study) |
| Things 3 | Check, drag | Haptics only on physical moments (picking up a task); a checked item lingers before leaving | secondary |
| Apple Pay | Paid | Checkmark plus two taps; sound "clearly a confirmation", not serious | primary (WWDC19) |
| Not Boring Habits | Daily check-off | Press-and-hold with build-up, haptic made from the sound, burst; "six or seven things in the checkbox" for a once-a-day action | primary |
| Robinhood | First trade | Confetti removed in 2021 after regulators called it gamification | secondary (CNBC) |

Duolingo's blog does not document its in-lesson micro-interactions; the Duolingo rows are worth checking by using
the app before copying anything.

## 4. Tools (checked 2026-12-05)

**iOS 17 built-ins cover the whole core system** (availability from Apple's documentation):
- `.sensoryFeedback` (17.0): success, warning, error, selection, increase, decrease, impact (weight or flexibility);
  `pathComplete` needs 17.5; `press`/`release` need iOS 26.
- Springs `.smooth` (bounce 0), `.snappy` (0.15), `.bouncy` (0.3), `spring(duration:bounce:)`.
- `PhaseAnimator`, `KeyframeAnimator`, custom `Transition` (17.0); `.contentTransition(.numericText(value:))` for
  rolling numbers (17.0); `matchedGeometryEffect`; `.symbolEffect` bounce/pulse/replace (17.0; wiggle/breathe/rotate
  and per-glyph `textRenderer` need iOS 18).
- `accessibilityReduceMotion` to branch every animation; Core Haptics for one custom pattern if ever needed.

**Libraries**: none needed.

| Library | Adds | Licence | Latest | Verdict |
|---|---|---|---|---|
| Pow (EmergeTools) | ~20 prebuilt transitions and change effects | MIT | 1.0.6, 2026-04 (maintenance only) | duplicates iOS 17; skip |
| Vortex (Paul Hudson) | particles, confetti | MIT | 1.0.6, 2026-11 | only if we choose a celebration; skip for now |
| Lottie (Airbnb) | plays designer-made animations | Apache-2.0 | 4.6.1, 2026-06 | needs illustration work; conflicts with D87 |
| Rive | interactive vector animation (Duolingo's characters) | MIT runtime; editor export watermarked on the free plan | 6.31.0, 2026-11 | conflicts with D87 |

## 5. Evidence

- Tactile feedback on touchscreen keyboards improved typing speed and cut errors (Hoggan et al., CHI 2008). *Causal,
  via a citing paper.*
- Progress-bar visuals change perceived wait (Harrison et al., CHI 2010). *Causal, numbers secondary.*
- Animated transitions improved tracking of what changed (Heer & Robertson 2007). *Causal.*
- No study ties micro-interactions to vocabulary retention, and none shows celebration alone drives persistence
  (docs/daily-session-research.md §2.3). The aim is quality and feel (D87).

---

## 6. Motion system (proposed by the assistant; slice 1 built 2026-12-05, D88; the founder reacts on the phone)

### Motion tokens (one place: `Shared/UI/Brand.swift`)

| Token | Spring | Used for |
|---|---|---|
| `quick` | `.snappy(duration: 0.2)` | small confirmations: a letter landing, a mark appearing |
| `move` | `.smooth(duration: 0.35)` | anything that travels: progress bar, card to card, panels |
| `celebrate` | `.spring(duration: 0.5, bounce: 0.2)` | once-a-day moments only |

Reduce Motion on: every token becomes a 0.2 s fade; nothing slides or scales.

### Haptic map (each type means one thing everywhere)

| Haptic | Means | Fires on |
|---|---|---|
| success | you got it | a right answer; the session done |
| warning | nearly | "could be better" / "close" |
| error | not this time | a wrong answer or a wrong try |
| selection | a value changed | a right hangman letter |
| impact soft | something snapped into place | the chunky button press (exists) |
| increase | a number you care about went up | the streak ticking up |
| none | — | typing, next card, hints, XP, opening the app |

### Moments map

| Tier | Moment | Today | Proposed |
|---|---|---|---|
| Many per session | Right answer | fill-in: word turns bold + haptic (D65); hangman: letters condense; sentence: verdict text appears | highlighter sweep behind the word (about 180 ms) + success on the same frame; nothing else moves |
| | Wrong answer / try | fill-in: the gap shakes + haptic; sentence: verdict text | no shake: a red-pencil strike over the wrong word (about 150 ms) + error; "could be better" gets warning |
| | Progress bar | jumps | `move` spring; nudges forward on a miss too |
| | Next card | content swaps in place | the card slides out left, the next in from the right (`move`, about 250 ms), skippable by tapping |
| | XP gained | chip springs (D76) | "+12" rises a few points and fades; the total rolls (`numericText`); no haptic |
| | Hint opened | appears | unfolds down from the Hint button (`quick`); no haptic |
| Once a day | Done for today | static screen | rows ink in one by one (about 120 ms apart); XP counts up; a "Done" stamp presses down with success and the only bounce (`celebrate`); no confetti |
| | Streak +1 | Profile number | digit rolls with one increase haptic |
| Rare | Word retained | button state | the yellow highlight "dries" into an ink underline (about 500 ms) + success |
| | Word saved (share sheet) | sheet text | a checkmark draws in, two light taps, the tray closes itself after about 1 s |
| Settings | Sound | none | a "Sounds" toggle, off by default; Ambient category; a sound only ever doubles a haptic |

### Build order (each slice checked on the founder's phone)

1. **In-session feedback**: tokens and haptic map in `Brand.swift`; right and wrong across the three exercises;
   progress bar; card-to-card; XP rise. The most frequent moments.
2. **Once a day**: the end screen's choreography; the streak tick.
3. **Rare and settings**: word retained, the share-sheet tray, the Sounds toggle.
4. **Audit the rest of the app** against the tokens (Words, word card, reader, capture screen).

No new dependency in any slice.
