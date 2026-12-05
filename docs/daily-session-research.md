# Daily session: research

Research for a daily practice package with a finish line ("done for today" + keep going). The founder
asked on 2026-12-05: Practice shows three exercise tiles at "35 of 35 left" and has rounds, but "no real
sense of accomplishment… it just doesn't feel like a daily encapsulated gamified experience." Done
2026-12-05 by two parallel passes (products; learning and motivation evidence), with the two load-bearing
claims re-checked against the page (marked ✔). Extends docs/streaks-stats-research.md and
docs/points-research.md; what those cover is not repeated.

Evidence labels as in those docs: **causal** = randomized study or A/B test; **meta-analysis**;
**observational**; **opinion**; **inferred** = our reasoning; **primary / secondary / unverified** for
product facts. Most academic sources were read as **abstracts only**; little of it is about vocabulary
and none of it about advanced ESL users of a spaced-repetition app.

---

## 1. What the products do

| | Session size | Types mixed? | End screen | After the goal | Goal vs streak |
|---|---|---|---|---|---|
| **Duolingo** | one lesson; up to 5–7 new words (P); "usually 15" exercises (S) | mixed, easy → hard (P) | XP, accuracy, time (S); streak animation after the day's first lesson (P) | never stops: 3 Daily Quests, the next lesson (P) | separate: 1 lesson keeps the streak (P) |
| **Anki** | 20 new / 200 reviews a day by default (P) | one type | "Congratulations! You have finished this deck for now." ✔ | Custom Study: raise limits, review ahead (P), with a warning ✔ | no streak |
| **Readwise** | Daily Review (default ~5, S); themed 1–15 (P) | one type; a bonus card closes it (P) | not documented | themed reviews any time (P) | streak = Daily Review done (P) |
| **Clozemaster** | rounds of 10 (S); Pro sets size (P) | one type | round results (P) | unlimited rounds (inferred) | goal streak = points goal met (S) |
| **Lingvist** | 2017: 100 cards/day; 2019: sets of 50, 4 days a week (P) | one type | trophy per set (P) | "a set or more" (P) | weekly target (P) |
| **Drops** | 5 min free, then a ~10 h wait (S) | mixed games (U) | wait timer (S) | free: no; paid: unlimited (S) | streak, no goal found |
| **Elevate** | 3–5 games (P) | mixed | not documented | not documented | streak only if the whole workout is done (P, snippet) |

Sources: blog.duolingo.com/improving-the-streak · /time-spent-learning-well · /how-duolingo-streak-builds-habit ·
/product-highlights · /guide-to-duolingo-practice-hub · github.com/ankitects/anki ftl/core/scheduling.ftl and
rslib/src/deckconfig/mod.rs · docs.ankiweb.net/filtered-decks.html · docs.readwise.io (reviewing-highlights,
themed-reviews) · readwise.io/changelog/stats · docs.clozemaster.com/article/103 · clozemaster.com/faq ·
forum.clozemaster.com/t/67329 · lingvist.com/blog/fewer-cards-per-day-faster-learning ·
apps.apple.com/gb/app/id939540371 (Drops developer reply) · apps.apple.com/us/app/id875063456 (Elevate).
Not reachable: Duolingo Help Center (JavaScript), Elevate support (403), no Drops help center.

**Patterns**
- **Every product has a bounded daily unit.** Units are small and fixed: a lesson, a round of 10, a set
  of 50, 3 quests, 5–15 highlights. Lingvist cut 100 cards a day to sets of 50, saying internal data
  showed faster progress (no numbers).
- **"Done" is a soft stop.** Anki says "finished for now", then explains what's held back and offers more,
  with a cost warning ✔: *"the more new cards you introduce, the higher your short-term review workload
  will become."* Duolingo never really stops. Only Drops hard-stops, and that's a paywall.
- **The streak asks less than the goal.** Duolingo let one lesson keep the streak and showed goal progress
  separately: +40% on 7-day streaks, but fewer learners reached their goal (already in our streak
  research). Elevate requires the full workout for the streak; it has published no results.
- **Several goals, easy first.** ✔ Duolingo on Daily Quests: *"The order of the Quests matters! The first
  is supposed to 'get you going' and is usually the 'easiest' to complete."*
- **The end screen reports first, then celebrates.** Duolingo shows XP, accuracy and time, then the
  streak animation; that animation measured +1.7% on new users' Day-7 activity (already in our research).

**Published A/B results on session size (Duolingo, no sample sizes given)**
- ✔ *"We tried out making lessons shorter in the hopes that learners might be motivated to do more
  lessons… ultimately the shorter sessions hurt TSLW"* (Time Spent Learning Well, June 2024). Duolingo
  now optimizes for the share of learners spending at least 15 minutes a day. *Causal, no numbers.*
- A quit-confirmation line ("Don't give up!…") reduced quitting. *Causal, qualitative.*

## 2. What the evidence says

### 2.1 Mixing exercise types, and same word vs different words

- **No study interleaves exercise *types* for vocabulary** (fill-in vs hangman vs sentence). *Inferred
  from searches that found nothing.* The interleaving literature mixes categories or grammar forms.
- **For word material, interleaving tends to hurt.** Brunmair & Richter 2019: 59 studies, overall
  g = .42, but g = −.39 for words (as cited by Pan et al. 2025). *Meta-analysis.* For L2 grammar it helps,
  but only across sessions, not within one (Pan et al. 2019: d = .53–.79 at one week with weekly sessions,
  none in one session; Nakata & Suzuki 2019: d = .64). *Causal.*
- **Retrieving the same word several times in a session helps, with diminishing returns.**
  - Nakata 2017 (n = 98): 5–7 retrievals beat 1–3, both immediately and 2+ weeks later. Per unit of time,
    though, one retrieval gave the most. *Causal, abstract only.*
  - Pyc & Rawson 2009: harder retrievals that still succeed (longer gaps) give stronger memory.
    *Causal.*
  - Folse 2006 (n = 154): three fill-ins beat one fill-in or one sentence. This was already the basis
    for D56. *Causal, abstract only.*
- **Writing sentences on first exposure can hurt learning a word's form** (Barcroft 2004). Webb 2005
  finds the opposite for productive use. The finding is contested and transfers only partly to advanced
  learners who already know the words. *Causal, abstracts.*
- **Set size matters less than spacing** (Nakata & Webb 2016). *Causal, abstract only.*

*Inferred for RetAIn:*
- Mixed vs blocked exercise types has no evidence either way, so decide it on UX grounds.
- The same word through all three exercises in one sitting is massed practice: each retrieval after the
  first is easy, and easy retrievals teach less. That matches what the founder felt before D79 ("too
  easy/almost irrelevant").
- Different words per exercise, with spacing across days, is the better default.

### 2.2 Session length and goal size

- **No study gives an optimal number of minutes or items for mobile vocabulary practice.**
  - Burston & Giannakou 2021: duration is not a meaningful moderator; heterogeneity is near 100%.
    *Meta-analysis.*
  - Li 2024 (n = 932): duration not significant. *Meta-analysis.*
- **A too-small unit can lower total practice:** Duolingo's shorter-lessons test above. *Causal,
  no numbers.*
- **Specific, hard but attainable goals beat "do your best"** (Locke & Latham 2002, d ≈ .42–.82,
  conditional on commitment and feedback). *Review of meta-analyses.*
- **Sub-goals help at the start, the overall goal near the end.** Huang, Jin & Zhang 2017: a hybrid plan
  reached the goal 57% of the time vs 34–39% for either alone. *Field experiment, abstract.*
- **Fixed vs adaptive goals.** Adams et al. 2017 (step counts): a fixed goal gave the bigger initial rise;
  adaptive goals decayed more slowly. *Causal, not vocabulary.*

*Inferred:* the evidence favours one specific, attainable daily goal counted in exercises, not minutes,
made of small parts (one block per exercise type). Don't make it tiny.

### 2.3 Completion moments, progress bars, stopping

- **A progress bar alone doesn't reliably cut quitting; its speed does.** Villar et al. 2013 (32
  experiments): constant-speed bars didn't help; fast-then-slow bars reduced drop-off; slow-then-fast
  bars increased it. *Meta-analysis (surveys).*
- **Tracking progress helps people reach goals:** Harkin et al. 2016, 138 studies, n = 19,951, d = 0.40.
  *Meta-analysis.*
- **Reaching a goal lowers effort right after it.**
  - Fishbach & Dhar 2005: progress frees people to turn to other goals. *Causal.*
  - von Rechenberg et al. 2016: activity peaks just before a badge and drops most the day after.
    *Observational.*
  - Heath, Larrick & Wu 1999: goals act as reference points (replicated 2024). *Causal.*
- **Framing the count matters.**
  - Koo & Fishbach 2008: "done so far" motivates when commitment is shaky; "left to do" when it's firm.
    *Causal.*
  - Etkin 2016: counting output raised output but lowered enjoyment and later continuation, except when
    the activity was framed as learning. *Causal, 6 experiments.*
- **Celebration itself has no RCT support.** Khajah et al. 2018: "near-win" animations had no reliable
  effect. *Causal, abstract.* The one measured win is Duolingo's streak animation (+1.7%, already
  recorded).
- **The Zeigarnik memory effect doesn't replicate** (Ghibellini & Meier 2025). The urge to resume an
  unfinished task (the Ovsiankina effect) does hold. *Meta-analysis.*

*Inferred:*
- A finish line should raise completion, but expect less practice right after it. That trade-off is
  real.
- Put the fast exercise first so the bar moves fast early.
- Report what the user learned, not just a count.
- Offer "Keep going" as more of the same, not a second goal to hit.
- Keep the celebration modest; nothing shows animation itself drives persistence.

## 3. Founder's own data (checked 2026-12-05)

n = 650 answers since 2026-10-28, QA testing mixed in, so treat as indicative. Practice days are bimodal:
either 1–3 answers or 20–30. Mean seconds per answer row, including retries:

| Exercise | Seconds | n (timed rows) |
|---|---|---|
| Fill-in | 16 | 116 |
| Use it (sentence) | 30 | 42 |
| Use it (explanation) | 32 | 10 |
| Hangman | 35 | 34 |

5 of each ≈ 7 minutes.

## 4. Open questions (founder)

See the proposal in the conversation of 2026-12-05; decisions go in the PRD log (D85).
- Session size: a fixed 15 (5 per exercise), or a size the user picks.
- Order: in blocks (fill-in → hangman → use it) or interleaved.
- Whether finishing the session counts for the streak (D74) or stands as its own daily win.
- What "Keep going" does, and whether the three exercise tiles stay.
