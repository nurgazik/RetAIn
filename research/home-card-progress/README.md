# Home card: how apps show progress, a goal reached and a personal best

*Research for the Practice home card (Look v2, D100), started 2026-12-13. The trigger was the Figma mock that shows "45 XP" next to a rosette reading "178".*

**Sample:**
- **30 apps:**
  - 9 games
  - 12 learning and reading apps
  - 9 fitness, wellness and habit apps
- **About 257 App Store screenshots viewed** by three research passes. 36 are saved in `inspirations/`.
- **About 30 written sources:** help centres, official blogs and one study.
- **Not verified directly:** claims taken only from search snippets, marked *(unverified)*. Three help centres (Khan, Headspace, Calm) blocked direct fetching.

Concepts: `concepts/index.html`, rendered as PNGs in `concepts/png/`.

## The answer in four lines

1. **Nobody puts today's number beside the all-time best in the same unit on a home screen.** None of the 30 apps does it. That is the "45 XP · 178" problem, and the research backs the diagnosis.
2. **A rosette next to a number reads as a rank.** Duolingo puts rosettes on league places 1–3, Elevate and Kindle use tiers like "Sapphire", and Strava uses medals. Our best-day badge borrows that visual language by accident.
3. **The goal is shown as one meter in the goal's own unit, and it closes.**
   - Apple Books turns its arc into a check mark.
   - Apple Fitness writes "665/750" and draws a second lap past the goal.
   - Duolingo's own A/B test found that tying the streak to a bigger daily goal *lowered* retention.
4. **Records are events, not fixtures.**
   - Apple shows "New Move Record" only on the day you beat it.
   - NYT Games and Chess.com show bests on the finish screen.
   - GitHub hides the best day entirely: it is just the darkest square.

**Recommendation: concept G.**
- The fifteen-exercise meter carries the card.
- XP and the best day are off the card until today comes *within reach* of the best, or beats it.
- The best day stays on the end screen and Profile, where it already lives.

## Findings by pattern

### 1. Closing a meter toward a goal

| App | What it does | Source |
|---|---|---|
| Apple Books | A daily-minutes arc that becomes a check mark once met. The year goal shows empty numbered placeholders, with "2 more books to reach your goal." | [support](https://support.apple.com/guide/iphone/set-reading-goals-iph6013e96f4/ios) · `meter--apple-books-goal-ring-and-record.jpg` |
| Apple Fitness | "Move 665/750 CAL": one number with the goal as its denominator. Past the goal, the ring overlaps itself ("64/30 MIN, 213%"). | [support](https://support.apple.com/en-us/guide/watch/apd3bf6d85a6/watchos) · `meter--apple-watch-ring-overflow-213.jpg` |
| Duolingo | "Earn another 20 XP today to reach your daily goal": the headline is the *remaining* amount. | [blog](https://blog.duolingo.com/improving-the-streak) · `meter--duolingo-earn-another-20xp.png` |
| Finch | "3 goals left today!" counts down, not up. | `meter--finch-goals-left-today.jpg` |
| Two Dots | Several small counters ("5 / 15") that each close quietly. | `meter--two-dots-per-colour-counters.jpg` |
| Balance | "Day 1 of 10" on plans, and a thin progress line in the player. No numeric daily goal on Home. | `meter--balance-plan-day-1-of-10.jpg` |

**Evidence that a big goal can backfire (Duolingo, 2020):**
- Learners on the "intense" daily goal were the least likely to keep a streak.
- Duolingo decoupled the two: one lesson now extends the streak, and the XP goal is tracked separately.
- Results: day-14 retention +3.3%, learners on a streak +10.5%, new learners on a streak +19%.
- The cost: fewer learners hit the daily goal.
- This is the same reasoning as D85/D99, where the goal counts exercises, not XP.

**Fits RetAIn:** yes, it is the core of A and G.

### 2. Personal best / racing your ghost
- **Apple Fitness:** the "New Move Record · 665 Calories" award tile appears on the record day itself (`best--apple-fitness-summary-new-move-record.jpg`). Apple's model is binary: a record or nothing.
- **Apple Books:** "Extend your 4-day reading streak. Record is 9 days."
  - One quiet line of text, no badge, and in a *different unit* from the ring (days, not minutes).
  - This is the closest direct answer to "45 vs 178".
- **Mario Kart:** the ghost of your best run exists only inside Time Trial, never on the menu. Source: fan wiki, `best--mario-kart-ghost.png`.
- **University of Bath, CHI 2020:** racing a ghost of yourself beat riding alone, and several past selves beat one.
  - The stated reason: rivals of similar ability give "a realistic chance of winning". ([press release](https://www.bath.ac.uk/announcements/self-isolating-get-fit-faster-with-multi-ghost-racing/); no sample size given.)
  - **What it means for RetAIn (my inference):** our best day (178) is about four times a typical session (45), so it is a ghost you rarely catch. That is an argument for showing it only when it's in reach.

**Fits:**
- B, a ghost always on the card: weak, because the best day is rarely beatable.
- G, the record only when in reach: strong.

### 3. Relative standing ("your 2nd-best day")
- **Strava** is the only app in the sample that does this: "PR", "2" and "3" medals, and "top three lifetime efforts" ([help](https://support.strava.com/hc/en-us/articles/19685360245005-Best-Efforts-Overview)).
  - Its Progress screen compares two same-unit numbers, but labels each with its time window ("▲12% vs previous period"; `relative--strava-progress-vs-last-period.jpg`).
- **Goodreads** compares you with your own pace instead: "2 books ahead of schedule" (`relative--goodreads-ahead-of-schedule.png`).
- **Apple:** no "2nd best" copy anywhere.

**Fits:** weak. It is competitive by design, and no calm app does it. Concept C is kept only for comparison.

### 4. A collection growing: outcome, not effort
- **Anki** counts word *state*: New / Young / Mature, where mature means the card's review interval is ≥ 21 days ([manual](https://docs.ankiweb.net/stats.html); `collection--anki-young-mature-heatmap.png`).
- **Clozemaster** steps each sentence through 0 → 25 → 50 → 75 → 100% mastered, and a miss resets it.
  - Its points are *derived from* mastery, so XP can't grow apart from memory ([docs](https://docs.clozemaster.com/article/103-how-do-points-work)).
- **Speak:** "43 sentences today · 1123 lifetime". Same unit, but labelled by scope, so the numbers don't compete.
- **Khan Academy** separates effort and outcome on purpose: energy points "measure effort… not a measure of mastery" *(unverified, from a search snippet)*.
- **Duolingo** dropped its mobile word count. Third-party writers say a word seen once isn't a word learned *(unverified as Duolingo's own reason)*.

**Fits:** strong in principle; this is concept D. RetAIn's real outcome is words getting stronger, and a count of words that grew stronger can't be farmed the way XP can.
- **The catch:** it needs a product definition of "got stronger" first, e.g. moved up a scheduler step or right first time.
- That is a decision for you, not a styling choice. It touches D76 (XP stays, just off the card).

### 5. The day told as a story
- **Oura:** a big score, then a serif headline ("Go get 'em!", "Almost there"), then one sentence of advice (`story--oura-*.jpg`). Words carry the state; the number is secondary. Oura's blog: "The goal isn't a perfect Readiness Score every day."
- **Goodreads Year in Books:** an illustrated open book, "8,273 pages read" (`story--goodreads-year-in-books.png`).
- **Pokémon GO Today View:** one card per thing happening now (`story--pokemongo-today-view.jpg`).
- **Balance** *(unverified, from a help-centre snippet)*: check-in answers shape the next session, and the instructor invites you back tomorrow.

**Fits:** yes, as tone. This is concept E, and G borrows its copy style.

### 6. Calendar / streak
- **Week rows of ticks:** Duolingo, Finch ("30 DAY STREAK"), Chess.com (with a 2-day grace period).
- **Best streak as one quiet column among peers:** Streaks ("23 BEST STREAK · 84.1% ALL TIME · 317 COMPLETIONS").
- **Heatmaps:** GitHub, Anki. Your record day is just the darkest square.
- **Softening in calm apps:**
  - Headspace lets you hide the streak *(unverified)*.
  - Calm lets you repair a broken streak *(unverified)*.
  - Readwise lets you recover a miss within 7 days.
  - Finch: "progress, not perfection".

**Fits:** the streak stays on Profile (D74); none of the concepts moves it to the home card.

### 7. Levels and ranks
- **Rank visuals:**
  - Duolingo league rosettes (`rank--duolingo-league-rosettes.png`)
  - Elevate leagues and "Expert" levels
  - Kindle's "Sapphire Reader"
  - NYT Spelling Bee's rank ladder
  - Balance's per-skill "Level 1" bars
- **The calm end of games drops scores altogether:** Alto's Odyssey Zen Mode has "no scores, no coins, and no power-ups"; Threes and Monument Valley have no score on screen.
- **Research caution:** learners can "become too fixated on gamification and get distracted from learning" ([arXiv 2203.16175](https://arxiv.org/abs/2203.16175)).

**Fits:** ruled out by D87 (no further gamification), and it explains why the rosette misreads.

## The concepts (`concepts/`)

The same day runs through every concept:
- the best day is 178 XP
- not started → 5 of 15 (45 XP) → goal reached (120 XP) → new best (190 XP)

| | Concept | What's on the card | Verdict from the research |
|---|---|---|---|
| 0 | Today's mock | XP + best-day rosette + ring | Two same-unit numbers, and a rosette that reads as a rank |
| A | The goal, nothing else | 15 segments, "5 of 15 · about 4 min left" | Strong; loses the record entirely |
| B | Race your best day | One XP number racing a "your best" marker | Clever, but the ghost is rarely beatable |
| C | Where today ranks | "Your 2nd-best day" | Weakest; Strava-only, competitive |
| D | Words, not points | Word chips light up; "9 words stronger today" | Strongest *idea*; needs a "stronger" definition (product decision) |
| E | The day as one sentence | A serif sentence carries the numbers | Good tone; heavier copy work for every state |
| F | A path of fifteen steps | Stepping stones to a flag | Calm and spatial; highest build cost |
| **G** | **The goal, and the record only when it's in reach** | A's segments; overflow marks for Keep going; "18 XP from your best day" only when close; "A new best day" once | **Recommended**: matches every finding above and keeps D76, D85/D99, D87 |

**Open questions G leaves for you:**
1. What counts as "in reach"? My placeholder is within 25% of the best day.
2. Should the "new best" moment also show on the end screen? That screen already shows best day in `StatColumns`.
3. Is D (words stronger) worth a follow-up as the long-term direction? It is the only concept that shows the outcome, not the effort.

## Sources not saved as images
- **Chess.com streak week row** (the download failed): https://images.chesscomfiles.com/uploads/v1/news/1879780.39d507e2.668x375o.10208b48d0b2@2x.png ([announcement](https://www.chess.com/news/view/announcing-streaks))
- **NYT Wordle / Connections stats:**
  - [Wordle help](https://thenewyorktimeshelpcenter.helpjuice.com/24611727334932-Wordle)
  - [Connections help](https://thenewyorktimeshelpcenter.helpjuice.com/28525912587924-Connections)
  - Connections counts "Perfect Puzzles" (0 mistakes): quality, not volume.
- **Pokémon GO Adventure Sync** weekly tiers: https://pokemongo.com/en/news/adventure-sync

Images are public App Store, support and blog screenshots, kept here only as internal reference.
