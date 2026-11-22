# Points: research (UX-27)

Research for a points system: what earns points, what they're for, and how they're stored. Done
2026-11-17 by three parallel research passes (products, evidence, economy and storage design). Five key
sources were then checked by fetching them, and every claim about RetAIn was checked against the code.

Founder's proposal going in:
- **Earn:** a modest amount for the first app open of the day, and points for each completed exercise,
  more for fewer errors, across all exercise types.
- **Spend: later.** Points may become part of monetization (unlock exercises, save a streak).
- **Compete: later.** Personal best day, a weekly leaderboard, challenging a friend.

D74 already says points will buy a streak save.

**Outcome (2026-11-17 → 2026-11-21):** the founder decided **D76** (PRD) and it was built 2026-11-21; how it works is in docs/architecture.md ("Points: XP") and diagrams/infra-points.md. §5 below is the draft as proposed, kept for the record. What changed from it: the founder replaced "half for practice the schedule didn't ask for" with **half from the 6th word per exercise per day**; dropped the bonus for moving up a box (the box isn't shown to users) and the comeback bonus; a hint costs XP in every exercise; a wrong sentence pays a little (2). The phone-made id (§5.7) turned out not to block XP, since each word scores once per exercise per day on its first try. §6's questions are all answered in D76.

Evidence labels: **causal** = randomized study or A/B test; **meta-analysis**; **observational** =
correlation; **opinion**; **inferred** = our reasoning, no direct source; **unverified** = secondary
sources or search snippets only; **abstract only** = full text not read. **✔ checked** = the quote was
re-read at the source on 2026-11-17.

---

## 1. What the products do

| | What earns points | Caps, repeats, farming | Points for opening | Errors and hints | What points are for |
|---|---|---|---|---|---|
| **Duolingo** | XP per lesson, scaled by correct answers; seen in Duolingo's screenshots: new lesson +35, review +5, Legendary (hard, no hints) +40 | No cap found; plain review pays little. "XP grinding can happen"; illegitimate XP removed from leagues | No | XP follows correct answers; hints: unverified | Weekly leagues (10 tiers), "Daily Most XP" badge |
| **Clozemaster** | (4 multiple choice, 8 typed) × (% mastered ÷ 25) ✔ | Reviewing before it's ready: **half** ✔ | No | Wrong = 0; a hint in typed mode: **half** ✔ | Leaderboards |
| **Busuu** *(snippets)* | 5 per activity, +5 for finishing a lesson; Smart Review +10; correcting others' writing earns | Repeating a lesson drops the finishing bonus | No | All right and all wrong score the same | Weekly leagues of 40 |
| **Drops** *(snippets)* | XP per session; harder tasks and longer words pay more; mixing new and review pays extra | Bonuses reward habit, "not grinding" | No (session and streak bonuses need a finished session) | Accuracy counts; values unverified | Weekly "Learning Ladder" |
| **Memrise** | **Removed points in 2025** ✔ | — | — | — | Now shows words learned and readiness |
| **Lingvist** | No points; 50-card sets and "study day" trophies | — | — | — | Badges |
| **Babbel** | No points; streak only | — | — | — | — |
| **WaniKani** | No points; levels unlock at 90% of a level's items | — | — | A miss moves the item down | Unlocks new content |
| **Readwise** | No points; Daily Review streak | — | — | — | Merch at 1 month and 1 year |
| **Anki** | None built in; the Leaderboard add-on scores time × reviews × retention | Retention under 10% pays 0; the add-on can't stop cheating (self-graded) | No; a day counts after 5 min | Low retention lowers XP | Two-week leagues (add-on) |
| **Quizlet** *(snippets)* | No XP; Match is timed; Learn has answer streaks | — | — | +1 s per wrong match | Match top scores |

✔ quotes:
- Clozemaster: "(4 points for multiple choice, 8 points for text input) x (% Mastered divided by 25)… Points are cut in
  half if you use a hint while playing text input or you review a sentence before it's ready for review… An
  incorrect answer gets 0 points."
- Memrise: "Points might feel nice, but they don't help you speak. So we're moving on!"

**Patterns**
- **No product pays points for merely opening the app.** The nearest are Drops' session bonuses and the
  Anki add-on's 5-minute minimum, and both need real activity first. This matches the streak research
  (docs/streaks-stats-research.md §1).
- **When points get farmed, products change what pays rather than add caps.** Duolingo re-weighted XP
  toward its main path and moved Monthly Challenges off XP. Busuu drops the bonus on repeats. Clozemaster
  halves early review. No product has an explicit daily XP cap that we found.
- **Review pays when the schedule asks for it.** Clozemaster pays more as a sentence is mastered, but
  half if reviewed early. Duolingo pays 5 for plain review and 40 for hard review.
- **Harder modes pay more.** Typed answers pay 2× multiple choice; Legendary pays 8× plain review.
- **Mistakes withhold points; none take points away.** Hints cost points where a rule is published.
- **Learning-first products are moving away from points.** Memrise removed them. Babbel, Lingvist,
  WaniKani and Readwise never had them. Duolingo kept XP but stopped optimizing for it (§2).

Gaps: the Busuu, Drops, Quizlet and Babbel help pages returned 403, so those rows come from search
snippets of the official pages. Duolingo's help centre and the Anki manual were not read.

Sources: blog.duolingo.com/time-spent-learning-well ✔ · blog.duolingo.com/ways-to-practice-in-duolingo ·
blog.duolingo.com/frontend-prediction · blog.duolingo.com/duolingo-leagues-leaderboards ·
blog.duolingo.com/achievement-badges · docs.clozemaster.com/article/103-how-do-points-work ✔ ·
help.busuu.com (articles 16910595408145, 16903635077649) · languagedrops.com/blog/learning-ladder-on-drops ·
explore.memrise.com/new-experience ✔ · lingvist.com/blog/fewer-cards-per-day-faster-learning ·
knowledge.wanikani.com (level-up, srs-stages) · readwise.io/changelog ·
shigeyukey.github.io/shige-addons-wiki/anki-leaderboard.html · help.quizlet.com (Match, Answer Streaks).

## 2. What the evidence says

No study isolates the effect of points on their own on vocabulary retention.

**Gamification helps learning a little; points mostly raise volume.**
- *Meta-analysis.* Sailer & Homner 2020: learning g = .49, the only effect that held in rigorous studies
  (abstract only; doi 10.1007/s10648-019-09498-w).
- *Meta-analysis.* Bai, Hew & Huang 2020: g = .50 (abstract only; doi 10.1016/j.edurev.2020.100322).
- *Meta-analysis of meta-analyses (new, small journal).* Khaer 2026: g = .68, shrinking to .29–.48 after
  correcting for small-study bias (econpapers RePEc:prv:jmerpv:2343).
- *Causal.* Mekler et al. 2017: points, levels and leaderboards raised output but not intrinsic motivation
  or felt competence (doi 10.1016/j.chb.2015.08.048).
- *Meta-analysis.* Cerasoli et al. 2014 (183 studies): incentives predict the **quantity** of
  performance; intrinsic motivation predicts its **quality** (abstract only; doi 10.1037/a0035661).

**Rewards for just showing up do the most harm; feedback helps.**
- *Meta-analysis, 128 studies* ✔. Deci, Koestner & Ryan 1999, effect on continuing the task voluntarily:
  - rewards for engaging in a task: d = −0.40;
  - rewards for completing it: d = −0.36;
  - rewards for performance level: d = −0.28;
  - positive feedback **raised** it, d = +0.33.

  Pressuring delivery ("you should keep it up") undermined more than informational delivery.
- *Meta-analysis, counterpoint.* Cameron, Banko & Pierce 2001: rewards closely tied to performance level
  don't harm motivation; harm comes when the reward is loose or signals failure (abstract only).
- *Caveat (inferred).* These studies mostly used tangible rewards. Virtual points sit between a reward and
  feedback, which may be why Mekler found no harm.

**Rewarding accuracy pushes people away from hard items; wrong attempts help learning.**
- *Causal.* Kornell, Hays & Bjork 2009: a failed retrieval followed by the answer improved later memory
  (doi 10.1037/a0015729). Pan & Carpenter 2023 review: wrong attempts help when the right answer
  follows (abstract only).
- *Causal A/B, 150,000+ children.* Savi et al. 2018, Math Garden: some children skipped effortful
  problems; delaying the skip button raised effort without losing engagement
  (doi 10.1016/j.compedu.2017.12.008).
- *Causal, ~15,000 children.* O'Rourke et al. 2014: "brain points" for effort, strategy and progress
  raised persistence. The 2016 follow-up found randomly awarded points did nothing (abstract only).
- *Unverified (secondary review).* Children offered rewards chose easier tasks (Harter; Pittman et al.).
- *Causal, counterweight.* Jansen et al. 2013: a higher preset success rate brought more practice and
  larger gains. Some ease raises volume (abstract only).

**Point systems get farmed; the fix is to pay only for activity that teaches.**
- *Company data* ✔. Duolingo 2024:
  - "When learners were focused on gaining XP for a Monthly Challenge, they could spend the last few
    days of the month gaming the system to earn XP in bulk", so it moved to quests.
  - "We've increased XP along the path so that XP rewards are proportionate to effort and learning
    outcomes."
  - Its learning metric counts time outside the main path at 0.5 weight (from the formula image's alt
    text).
- *Observational.* Baker et al. 2006: "gaming the system" (guessing, clicking hints through) goes with
  lower learning gains.
- *Observational.* Anderson et al. 2013, Stack Overflow: activity rises before a badge threshold and
  falls after.
- *Documented countermeasure.* Stack Overflow caps reputation from votes at 200 per day.

**Leaderboards act like hard goals; the bottom of an absolute board suffers.**
- *Causal.* Landers et al. 2017: a leaderboard lifted performance to the level of a difficult goal.
- *Quasi-experimental.* Bai, Hew, Sailer & Jia 2021: relative boards (showing only nearby ranks) helped
  the top third, and bottom-ranked students preferred anonymity (abstract only).
- *Causal, small.* Hanus & Fox 2015 (in the streaks doc): badges plus a leaderboard lowered motivation
  and exam scores.
- *Unverified.* Duolingo leagues (cohorts of 30) "+17% learning time": the figure is secondary only.
- No head-to-head study of a personal best against a leaderboard was found.

**Spendable currency.**
- *Quasi-experimental.* Dicheva et al.: virtual currency raised out-of-class practice but not intrinsic
  motivation.
- *Scenario experiments, n = 532 gamers.* Evers et al. 2015: buying functional advantages lowered how
  skilled and high-status the buyer seemed, more than buying cosmetics did.
- No learning-app study on mixing paid and earned currency was found.

## 3. Score vs currency, and storage

**Separate the score from the currency (inferred, but consistent across products).**
- Duolingo's XP ranks leagues and its gems buy things, streak freezes included.
- If spending lowered your score, the score would stop measuring effort, and spenders would drop down the
  leaderboard.
- If currency can be bought, a leaderboard ranked on it is pay-to-win.
- Two currencies (earned soft and paid hard) only pay off once real money is involved; until then one
  earned currency is enough.
- Game-economy rule: **sources** (where currency comes from) and **sinks** (what it's spent on) must
  roughly balance. A surplus with nothing to buy makes the currency worthless (Android Developers 2015;
  Unity; Machinations). So decide what points buy before choosing earn rates.

**Storage.**
- **Score: derived when read, no table** (D74's rule). A formula change rescores all history, which is
  fine because the score buys nothing (Fowler, Event Sourcing).
- **Currency: an append-only ledger.** Each earn or spend is a row with a signed amount, frozen when
  written. Corrections are new rows; the balance is the sum (Square Books; Modern Treasury). A balance
  recomputed from a changing formula would move when the formula changes, and could go negative after a
  spend. Game backends work the same way: Nakama's wallet is read-only from the client and changes only
  through a server-side ledger.
- **Idempotency:** each row carries a unique source key (an answer id, a day, an App Store transaction id),
  so a retry can't pay twice.

**App Store** ✔ (Review Guidelines, updated 2026-10-16).
- 3.1.1: "If you want to unlock features or functionality within your app, (by way of example:
  subscriptions, in-game currencies…) you must use in-app purchase."
- 3.1.1: "Any credits or in-game currencies purchased via in-app purchase may not expire."
- 3.2.2(x) allows rewarding actions like "completing a level".
- No clause addresses currency that is **earned** and spent on features. Duolingo spends earned gems on
  freezes, so earned points look allowed (inferred; confirm before launch).
- Selling points brings in 3.1.1 in full. Prize leaderboards bring in contest rules (5.3).

**Anti-cheat for leaderboards.** Scores must be computed on the server, never posted by the phone
(Microsoft PlayFab docs; Game Center scores are posted by the phone, and cheaters can only be removed by
hand). RetAIn already judges every answer on the server and re-checks hangman's guess log
(`practice.py:403-413`).

## 4. What RetAIn has today (checked 2026-11-17)

**Facts a score can use, by exercise:**
- **Fill-in.** Every try is a row (`app.py:259`), with `correct`, so wrong tries before the right one can
  be counted. Hint options are in `practice_attempts.hint` (`db.py:126`). Hint events with timing are in
  `events` (since 2026-11-16).
- **Write a sentence.** `verdict` (natural / could-be-better / wrong) and `p_natural`. There is no error
  count, only a verdict.
- **Hangman.** `hangman_games`: `wrong` (0–6), `hint`, `won`, `seconds`, the guess log. One game per word
  a day (`app.py:287-289`).
- **Every answer.** `box_before`, `box_after`, `due_after`, `seconds` (`db.py:129-133`), so "the word
  moved up a box" is a fact.
- **Reads.** An `open` event after 10 s in the reader. Active days are already computed in `stats.py`.

**Gaps:**
1. **Answers have no phone-made id.** `practice_attempts` has none (`db.py:113-134`), unlike
   `events.client_id UNIQUE`. A retried request after a timeout stores a second row, and a score would
   count it twice.
2. **The server would accept a second sentence for the same word.** The write route doesn't refuse
   one (`app.py:295-307`); hangman's route does (`app.py:287-289`). The app never offers it: a word with
   a sentence drops out of the exercise (`PracticeView.swift:15`). A second one only arrives from a lost
   reply the user re-sends (gap 1) or a request sent outside the app. Only the first should score.
3. **Whether a word was answered before the schedule wanted it** (the internal `part`, ahead vs today)
   sits only in the day's set JSON (`db.py:109`), not on the answer. It can probably be rebuilt from the
   previous answer's `due_after` (inferred).
4. **Older answers lack some fields.** Answers from before D74 have no `seconds` or box before and after;
   hint events start 2026-11-16.

**Verdict:** a derived score is possible today with no new table, once gap 1 is closed. A currency needs
its own ledger table (D74 already plans a streak save as "its own fact for that day").

## 5. Draft design for the founder to react to (not decided)

Everything here is a proposal built from §1–4. The numbers are placeholders.

1. **Score now, currency later.**
   - The score is earned only, never spent, and derived when read. A personal best day can be shown now.
   - The currency comes when there's something to buy: a ledger, earned alongside the score.
2. **Exercises: pay for the attempt, add a bonus for getting it right, never subtract.**
   - Each exercise pays a base amount for an honest attempt, plus a bonus for a clean answer.
   - Weighted by difficulty: write a sentence > fill-in > hangman.
   - A hint halves the bonus (Clozemaster).
   - Only the first attempt of each exercise per word per day pays (the schedule already works this way).
3. **Pay for progress.**
   - A bonus when a word moves up a box, read from `box_after > box_before`.
   - Possibly a bonus when a word you missed comes back right.
   - Shown as feedback ("+3: *ubiquitous* moved up"), which is the framing that helped in Deci 1999.
4. **Practice the schedule didn't ask for pays half.** These are the internal "ahead" words, half as in
   Clozemaster and Duolingo. Internal only: the app still shows one list (D66).
5. **No points for opening the app.**
   - Instead, a daily bonus for the **first read or answer** of the day, the same rule as the streak (D74).
   - A **comeback bonus** on the first active day after a gap (Milkman 2021, in the streaks doc).
6. **Reads earn points** (the `open` event, once per piece per day). Otherwise points pull attention from
   reading, the core loop, to practice.
7. **Before anything ships:** a phone-made id on answers (gap 1).
8. **Later:**
   - Leaderboards rank the score, relative and in small cohorts, with the bottom ranks hidden.
   - Points buy slack (streak saves) and maybe extra exercises, never learning shortcuts.
   - Whether points are ever **sold** is a P2 decision: selling them makes them a hard currency (in-app
     purchase, no expiry) and makes leaderboards pay-to-win.
9. **Watch for side effects** after launch: the share of practice the schedule didn't ask for, the mix of
   exercises chosen, the skip rate, and whether reads drop.

## 6. Open questions (founder)

- Daily points: first open (as proposed) or first read or answer? Add a comeback bonus?
- Exercises: how much of an exercise's points depend on accuracy? Do harder exercises pay more?
- Should a word moving up a box earn points?
- Do reads earn points?
- Should practice the schedule didn't ask for pay less? This is internal, never shown as "due".
- Score now and currency later (two numbers), or one number now?
- Will points ever be sold? This is the P2 monetization decision and can wait, but it shapes leaderboards.
