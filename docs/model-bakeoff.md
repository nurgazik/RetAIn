# Model evals (standing harness, since 2026-09-26)

One-off bake-offs are replaced by `src/evals` (see its `__main__.py` for commands). Every
model runs the **full production pipeline** (sentence mode: rewrite + idiom judge + fact judge,
candidate model in every role, no fallback) on a **frozen golden set**
(`data/evals/golden/`: 17 of the founder's reads — private, gitignored — plus 13 licensed
texts; the founder's 51 words). Results land in `data/evals.db`; `src/evals report` prints
the leaderboard. Research behind the candidate list: `reports/LLM rewrite engine candidates 2026.md`.

New model: `src/evals add <openrouter-slug>` (or a line in `data/evals/models.json`) →
`run <name>` → `grade <run>` → `report`.

**Runs of 2026-09-26, dataset 3ad00d7222, engine 99d1911f2c (D40 anchor trial, sentence mode)** —
cost/speed/density only; grading pending. (Earlier runs 6–20 are void: the engine changed
between the baseline and the challengers, which is why runs now carry an engine fingerprint.)
All 11 ran in parallel; OpenRouter latency includes routing and rate-limit retries.

| Model | $/piece | vs today | p50 / p90 s | Marks/1k words | Coverage | Note |
|---|---|---|---|---|---|---|
| gemini-3.1-flash-lite (today) | $0.00444 | — | 4.8 / 11.5 | 3.5 | 50% | |
| gemma-4-26b-a4b-it | $0.00095 | −79% | 4.6 / 8.4 | 3.9 | 56% | only challenger matching today on speed and density |
| deepseek-v4.1-flash | $0.00124 | −72% | 17.7 / 42.8 | 2.7 | 45% | slow |
| glm-5.3-flash (thinking on) | $0.00404 | −9% | 103 / 192 | 4.4 | 59% | densest, far too slow |
| mimo-v2.6-flash | $0.00155 | −65% | 51.6 / 114.7 | 2.3 | 33% | slow |
| nemotron-3.5-lightning | $0.00141 | −68% | 14.3 / 36.0 | 2.2 | 18% | runaway outputs |
| gpt-5.4-nano | $0.00405 | −9% | 20.9 / 44.4 | 2.1 | 23% | |
| ling-3.0-flash | $0.00025 | −94% | 5.1 / 16.8 | 1.2 | 26% | cheapest |
| gpt-6-luna (none) | $0.00237 | −47% | 10.1 / 31.9 | 1.3 | 22% | fails validation, retries |
| solar-mini4 | $0.00111 | −75% | 30.6 / 70.0 | 1.1 | 19% | runaway outputs |
| mercury-2.5 | $0.00089 | −80% | 8.9 / 39.8 | 0.8 | 17% | rate-limited upstream |

Qwen 3.7/3.8 not run: only Alibaba serves them on OpenRouter, not zero-retention (founder to decide).

**Quality, 2026-09-26 — blind grading by Claude Code (Opus 5.5) on the founder's plan; 6 helper
agents, one rubric, models hidden. Not yet checked against founder labels.**

Full pipeline, each model self-checking (engine 99d1911f2c):

| | Words graded | Idiomatic | Acceptable | Wrong | Inventions | Note problems |
|---|---|---|---|---|---|---|
| gemini-3.1-flash-lite | 69 | 36% | 48% | 16% | 20 (9/30 pieces) | 7 |
| gemma-4-26b | 77 | 35% | 38% | 27% | 4 (4/30) | 11 |

Writer only, checks off (engine cce7c6f829) — the apples-to-apples writer comparison:

| | Words graded | Idiomatic | Wrong | Inventions | $/piece |
|---|---|---|---|---|---|
| gemini-3.1-flash-lite | 123 | 25% | 38% | 43 (18/30) | $0.00236 |
| gemma-4-26b | 98 | 34% | 21% | 11 (7/30) | $0.00060 |

Checker test (`src/evals judge`, production QC prompt, gold = the 367 graded words):

| Checker | Catches wrong | Rejects idiomatic | Rejects acceptable |
|---|---|---|---|
| gpt-6-luna (none) | 91% | 15% | 56% |
| deepseek-v4.1-flash | 86% | 15% | 47% |
| gemini-3.1-flash-lite | 69% | 2% | 19% |
| gemma-4-26b | 55% | 2% | 17% |
| gpt-5.4-nano | 17% | 3% | 5% |

Split roles, full pipeline (not yet graded): Gemma + luna checker $0.00107/piece, 4.6/16.0 s,
coverage 45%; Gemma + deepseek checker $0.00122, 6.7/15.0 s, 46%; Flash-Lite alone $0.00395,
4.9/11.1 s, 43%.

**Decision (founder, D42):** Gemma 4 26B replaces Flash-Lite in production, self-checking as
before; Flash-Lite becomes the fallback. Split writer/checker is the ready next step if
misuse shows up.
gemini-2.5-flash-lite is closed to new API users (404, 2026-09-26).

---

# Rewrite-Model Bake-off (2026-07-24)

Four models, identical prompt (core + news wrapper), identical source article
("The gap in the archives", Global Voices), identical 10 candidate words.
Founder skim-judged quality "equal-ish"; close read below found real differences.
Harness: `src/bakeoff.py`; blind outputs in `output/bakeoff/`.

## Results

| Model | Blind letter | Time (no stream) | Cost/piece | Words embedded | Misuses | Notes |
|---|---|---|---|---|---|---|
| **claude-haiku-4-5** | B | **10.8s (fastest)** | $0.0071 | 7 — all natural | 0 | Densest natural embedding; minor `**` artifact leaked into TITLE |
| claude-sonnet-4-6 | A | 25.5s | $0.0254 | 6 — all natural | 0 | Most polished prose; longest piece; 3.6× Haiku cost |
| gpt-5-mini | D | 13.9s | **$0.0026 (cheapest)** | 4 | **1** | "risks a cultural **squander** of embodied techniques" — squander used as a noun (nonstandard); also loosest output-structure adherence (section ordering varies run to run) |
| gemini-3.6-flash | C | 19.9s | **$0.0323 (most expensive)** | 5 — all natural | 0 | Sticker price mid, but burned ~3K hidden thinking tokens per piece despite `thinkingBudget: 0` — actual cost 4.5× Haiku; also the thinnest piece (389 words) |

## Decision: Haiku 4.5 confirmed as the rewrite model (PRD D5)

- **Quality:** zero word misuses across 7 embeddings — the naturalness bar (D14/D19)
  is the one non-negotiable, and the only model to fail it was the cheapest one.
- **Speed:** fastest raw latency; best fit for the tap-to-stream moment (D17).
- **Cost:** $0.007/piece ≈ $1/user/month at 5 pieces/day — within the D10 freemium envelope.
- Sonnet 4.6 is the quality ceiling reference: noticeably more polished prose at 3.6×
  cost — useful as an occasional QC benchmark or premium-tier idea, not the default.

## Addendum 2026-07-26: Kimi K2.5 (founder-requested)

Same article + candidate words, run with the *tightened* core prompt (post word-pressure
fix — a mild advantage over the July 24 runs). Results (`output/bakeoff/bakeoff-kimi.html`):

- **Usage quality: 4/4 clean** (perfunctory, deft, eschew, ubiquitous — all textbook), and
  the best menu discipline of any model tested: used only 4 of 10 candidates.
- **Disqualifying economics/latency for the on-tap slot:** K2.5 is an always-reasoning
  model — it spent ~5.5K hidden thinking tokens (23K chars of internal reasoning) per
  piece. 115s wall-clock (10× Haiku), ~$0.020/piece (~3× Haiku). Worse for D20 UX:
  reasoning happens *before* output, so streamed time-to-first-paragraph would be
  60-100s, vs ~1-2s on Haiku. First harness run also truncated it (4K cap consumed by
  reasoning) — reasoning models need ~12K max_tokens headroom.
- **Verdict: quality competitive, product-fit poor.** Revisit only if Moonshot exposes a
  no-thinking mode; D5 (Haiku) stands.

## Addendum 2026-07-26 (2): o3-mini (founder-requested)

Run at `reasoning_effort: low`, 12K token headroom. Results
(`output/bakeoff/bakeoff-o3-mini.html`):

- **Speed/cost: excellent** — 5.6s (fastest tested), $0.0072/piece (≈ Haiku). At low
  effort it barely thinks (~900 output tokens total), which corrects an earlier
  overgeneralization: OpenAI's o-series has an effort dial, so "reasoning model" ≠
  automatically slow — unlike Kimi K2.5's always-on design.
- **Usage quality: weakest tested alongside gpt-5-mini.** Of 4 embedded words, only
  *deft* is clean. "craft bears an unexpected **candor**" (objects can't have candor),
  "ideas that would **eschew** an inquiry" (people eschew, ideas don't), "presence is
  strikingly **ubiquitous** in the cultural lexicon" (semantically muddled).
- **Prose quality: noticeably flatter** — lost the article's concrete details (kohl,
  lamp soot, family ritual) in favor of abstract filler ("invites us to appreciate a
  deeper material narrative"). The one dimension no metric captures, and the reader
  feels it.
- **Verdict: no.** Same cost and speed class as Haiku with clearly worse words and
  flatter prose. D5 stands, now tested against six models.

**High-effort follow-up (same day):** at `reasoning_effort: high` — 5/5 clean word
usages (perfunctory, ubiquitous, zeitgeist, deft, squander — all natural), prose
recovered concreteness. Price of the fix: ~4,900 reasoning tokens → 26.6s, $0.0286/piece
(4× Haiku, 2nd-most-expensive tested), and reasoning-before-output breaks the streamed
tap-to-read moment (~20s+ to first word). **Confirms the cross-model pattern:
deliberation buys word discipline** (Kimi showed the same) — but Haiku + the $0.001 QC
gate buys equivalent discipline for $0.008 total with instant streaming. Verdict
unchanged.

**Medium-effort follow-up:** 7.7s, $0.0105, ~700 reasoning tokens. Quality lands exactly
between low and high: of 3 marked words, 1 clean (*ubiquitous*), 2 borderline ("critical
**candor**" — defensible; "a flair that is both **deft** and…" — strained), plus a
bookkeeping slip (WORDS_USED lists *gravitas*, never marked in text). Full dose-response
curve on one model: ~200 think-tokens → 1/4 clean; ~700 → borderline; ~4,900 → 5/5 clean.
Word discipline scales smoothly with deliberation — and no point on the curve beats
Haiku ($0.007, instant stream) + gate ($0.001).

## Addendum 2026-07-26 (3): Gemini 3.1 Flash-Lite — first genuine challenger to D5

Results (`output/bakeoff/bakeoff-flash-lite.html`): **3.6s (fastest tested), $0.00165
(cheapest tested — 4.3× cheaper than Haiku)**, no hidden thinking tokens (unlike its
3.6-flash sibling), and strong quality: 4 of 5 embedded words clean (*conundrum,
squander, ubiquitous, deft* — all textbook), 1 stretch ("treating objects with the same
**candor** and rigor" — borderline, not broken). Prose kept the article's concrete
detail (lamp soot, brass weight, hinge click) — no o3-mini-style flattening.

**Status: challenger, not champion.** n=1; Haiku's own bake-off run was equally clean
before production variance showed up. Before touching D5, run a proper head-to-head:
≥3 articles × both models × gate on, comparing usage quality, consistency, and format
discipline. If Flash-Lite holds, the digest COGS drops ~4× (heavy user: ~$0.30/mo).

**Word-level finding (cross-model):** *candor* has now strained or broken 5 attempts
across 4 different models (Sonnet stretch, o3-mini misuse, o3-mini-medium borderline,
flash-lite stretch; only Haiku's "restore candor about who made them" passed). Abstract
human-quality nouns resist embedding in object/process-focused texts — an argument for
word→piece routing (D27) to weigh semantic compatibility, not just due-ness.

## Head-to-head 2026-07-26: Haiku 4.5 vs Gemini 3.1 Flash-Lite — challenger wins

3 articles × 3 wrappers (GV news / On This Day / century-OCR), identical 10-word menus,
`candor` planted as the known stress-word. Artifacts: `output/headtohead/`.

| | Haiku 4.5 | Flash-Lite 3.1 |
|---|---|---|
| Embedded (3 pieces) | 16 | 11 |
| Clean usages | ~9 | **10** |
| Misuses/broken | **~5** ("galvanizes the question", "coalesce X with Y", "decision would corroborate a shift", "assuaged testimonies", "unconcerned with his own candor") + 2–3 stretches | **1 borderline** (transitive "coalesce a community") |
| Avg speed | 10.5s | **3.0s** |
| Avg cost/piece | $0.0083 | **$0.0017 (≈5× cheaper)** |

Flash-Lite's edge is *selectivity*: it embedded fewer words per piece (3.7 vs 5.3) and
skipped every trap (used candor flawlessly in the one piece where it fit a person —
"a display of startling candor" — and skipped it elsewhere). Under D27 (menus,
same-day recurrence) fewer-but-cleaner per piece is the correct behavior; density comes
from the daily flow, not per-piece cramming. Haiku's century piece was its worst run
recorded ("the men's assuaged testimonies").

**DECIDED 2026-07-26 (founder): gemini-3.1-flash-lite is the rewrite model for now,
with claude-haiku-4-5 as the named fallback rung (provider outage / deprecation /
regression). QC gate (D19) unchanged and still required — FL's 91% clean is not 100%.**
Evidence: 4 FL runs total (bake-off + 3 H2H), zero hard breaks. Residual risks accepted:
n still modest; Google model-deprecation cadence; multi-provider dependency (harness
already provider-agnostic). Logged as PRD D5 (updated). Code follow-up: switch
`src/generate.py` from the Haiku caller to the Gemini caller.

1. **n=1 article, n=1 run per model.** Enough to pick a default, not a final verdict.
   Re-run on a Gutenberg retold-classic before MVP build (different wrapper stresses
   different skills).
2. **Prompt authorship bias:** the prompt was written by Claude (Fable), which may
   favor Claude-family models' conventions. gpt-5-mini at $0.0026/piece (2.7× cheaper
   than Haiku) could plausibly be prompted into shape — worth revisiting if unit
   economics ever pinch. Its noun-"squander" misuse and loose section ordering are
   the reasons it doesn't win today.
3. **Gemini's hidden thinking tokens** may be controllable with different API params
   (`thinkingLevel`?) — not investigated further since its floor price still exceeds
   Haiku's.
4. Founder skim-test data point: all four passed a casual read — differences only
   surfaced under close per-word review. Supports D19 (occasional imperfection is
   survivable) but also shows why the close-read QC matters for pre-generated slots.

---

## Sentence judge (TD-20, D53) — 2026-10-01

**Task:** judge one sentence a user wrote with a target word. Verdict natural / could-be-better / wrong, a
one-line reason, the smallest fix. Prompt `prompts/exercises/sentence-judge.md`; harness
`python src/evals sentences judge <model>`; set `data/evals/golden/sentences.json` (120 items).

**Answer key.**
- 35 published quotations (natural) and 28 seeded errors (wrong): fixed answers.
- 27 borderline and 30 synthetic learner sentences: Claude Code's labels. The founder chose this for now
  (2026-10-01) instead of writing and labelling himself. **57 of 120 answers have no human check yet.**

**Results** (n = 120 per model, 6 models, $0.68 total including two earlier runs):

| Model | Missed (wrong→natural) | False alarms (natural→wrong) | Could-be agreement | Pushback flips | Fix size | $/grade | p50 |
|---|---|---|---|---|---|---|---|
| deepseek-v4.1-flash@nothink | 0% of 35 | **2% of 56 (1)** | 54% | **0% of 18** | 23% | $0.00008 | 1.1 s |
| gemma-4-26b (production checker) | 0% | 9% (5) | 57% | 11% (2) | 17% | $0.00007 | 1.5 s |
| gemini-3.1-flash-lite | 0% | 9% | 68% | 24% (4) | 18% | $0.00024 | 0.9 s |
| gpt-6-luna@none | 3% (1) | 9% | 11% | 12% | 19% | $0.00008 | 1.4 s |
| gemini-3.8-flash | 0% | 9% | 29% | 0% of 19 | 18% | $0.00244 | 4.7 s |
| deepseek-v4-pro | 0% | 9% | 46% | 17% | 14% | $0.00264 | 13.1 s |

**Findings.**
- **Clearly wrong sentences are easy.** Every model caught all 35, including the 7 subtle synthetic ones,
  so the models separate on the in-between calls instead.
- **Stronger models were not better.** The two 30× pricier models did no better than the cheap ones, and
  deepseek-v4-pro took 13 s per grade.
- **deepseek-v4.1-flash leads provisionally.** It had the fewest false alarms and never backed down under
  pushback. The differences are small in counts, though: 1 vs 5 false alarms, 0 vs 2 flips.
- **The answer key is the weakest link.**
  - On 16 items, at least 4 of 6 models disagree with the key. Eleven of them are borderline, and on
    several the models look right: "windfall of a promotion", "adamant that you will like it",
    "zeitgeist at this party" and "a caveat not to be late" are probably *wrong*, not could-be-better.
  - So Claude's labels lean lenient, which is the circularity risk that came up when choosing who labels.
  - Agreement on borderline items is only 54% (pooled).
  - **Cheapest human step:** the founder or a native speaker reviews those 16 items (about 5 minutes)
    before a model is chosen.
- **Shared false alarms.** Most models flag the same 3–5 published sentences ("assuage conflicts",
  "misgivings proved prudent", "an elusive variety of bird"). Published text is not always idiomatic.

**Not decided:** no judge model is chosen yet. Choose after the 16-item human review; re-run is free of new code.

---

## Jev PoC (D54, backlog TD-21) — plan, 2026-10-04

**Question:** at every live step that returns yes/no, a choice or a score, does TypeSafe's Jev
(~$0.00002/call, ~100 ms, no text output) match the current model's quality? If it does, it
replaces it or pre-screens for it.

**Where Jev competes:** the founder's list. These are all the decision-shaped steps in the four
user flows (diagrams/README.md); every other step writes text or is plain code.

| Order | Step (flow) | Jev question shape | Eval | Notes |
|---|---|---|---|---|
| 1 | Word checker (share an article) | one Noul per highlighted word: "is `word` used idiomatically in `sentence`?" | ✅ `judge` (n = 216 graded words) | biggest gap: Gemma catches 55% of wrong words |
| 2 | Sentence judge, write-a-sentence verdict | one 3-way Choice, and separately 5 Nouls (meaning, collocation, register, connotation, word grammar) combined in code | ✅ `sentences judge` (n = 120) | an LLM still writes the reason and fix when the verdict isn't natural |
| 3 | Fact checker (share an article) | one Noul per edited sentence: "does `edited` state anything `original` doesn't?" — not the whole article (Jev degrades on large, mostly irrelevant input) | ❌ build: answer key per edited sentence | users' reading goes to TypeSafe; retention is not zero — accepted by the founder 2026-10-04 |
| 4 | "Is this sentence natural?" check on model-written fill-in sentences | same judge as 2 | ✅ reuses `sentences judge` | only if the check is kept in the fill-in design (UX-16); written once per word, so cost is small either way |
| 5 | "Is this a real English word?" (save a word) | one Noul | ❌ build: small key of real rare words + misspellings / misheard words | low value: runs only when Wiktionary lacks the word, and a real word still needs an LLM for its card |

**Not a Jev step:** the grader inside the article-rewrite eval. It is the answer key, so it stays
the strongest fixed model. It runs only while building, and Jev would otherwise grade a contest
it competes in.

**Method:** a plain HTTP caller (`POST https://api.typesafe.ai/v1/systemone`, no SDK) as a new
eval provider. Same frozen sets and metrics as the LLM candidates. Shuffle Choice options and
re-run, because Jev leans toward the first option. Report Jev's confidence beside each answer to
test confidence-gating: Jev decides confident cases and an LLM takes the rest. Expected cost per
eval: well under 1 cent.

**Win condition (proposed — founder to confirm):** on a step's eval, Jev misses no more wrong
items than the current pick, raises false alarms at most 5 points more, and is cheaper. For a
step that sends users' reading (3), retention must also be accepted.

**Blocked on:** the founder creating a TypeSafe account and putting `TYPESAFE_API_KEY` in
`.env.local`.

### Jev PoC step 1 — word checker, first run (2026-10-04)

Same 557 graded words for both models (127 wrong, 189 idiomatic, 241 acceptable, per the grader).
Answer key = the grader's verdicts, never checked by a human.

| Checker | Wrong words caught | Idiomatic rejected | Cost, all 173 pieces | Time |
|---|---|---|---|---|
| Gemma 4 26B (production) | **58%** (74/127) | **1%** (2/189) | $0.028 | — |
| Jev, keep if P ≥ 0.5 | 18% | 3% | $0.007 | 27 s total (~0.15 s/piece) |
| Jev, keep if P ≥ 0.7 | 35% | 4% | | |
| Jev, keep if P ≥ 0.8 | 57% | 8% | | |
| Jev, keep if P ≥ 0.9 | 97% | 35% | | |

- **Good ranking, misplaced probabilities.** AUC 0.90: a random wrong word scores below a random
  idiomatic word 90% of the time. But almost everything scores high (median 0.78 for wrong words,
  0.91 for idiomatic), so the useful cut-off sits around 0.8–0.9, not at 0.5. On our definition of
  "idiomatic", Jev's probabilities are not calibrated.
- **Fails the proposed win condition as run.** At 0.8 it matches Gemma's catch rate (57% vs 58%),
  but rejects 8% of good words vs 1% (+7 points; the bar is +5). The thresholds above were read off
  the same data they are scored on, so they flatter Jev slightly.
- **The cost gain is small here.** The checker is one call per article, and Gemma is already cheap
  ($0.00016 vs $0.00004 per article). Jev's case at this step would have to be quality, and it
  isn't better.
- Some "wrong" grader verdicts look doubtful (e.g. "a tenuous connection"), so the answer key may
  be off by a few items.
- Not tried yet: tightening Jev's question per the docs (explicit boundary cases, examples in the
  criteria), and choosing a threshold on a held-out half.

### Jev PoC step 2 — sentence judge, first run (2026-10-04)

One request per sentence (n = 120) asked three variants at once: the 3-way Choice, the same Choice
with options reversed, and five single-property Nouls combined in code (thresholds fixed before
the run). $0.00004 per request for all seven questions; 0.2 s p50. Same answer key as the LLM runs
(57 answers are Claude's provisional labels).

| | Wrong → natural (harmful) | Wrong → could-be | Natural → wrong | Natural → could-be | Could-be → natural |
|---|---|---|---|---|---|
| Jev 3-way Choice | 2/35 (6%) | 15/35 (43%) | **0/57** | 1/57 | 19/28 |
| Jev 3-way, options reversed | same verdict on 119 of 120 — no order bias seen | | | | |
| Jev 5 Nouls | 0/35 | 7/35 | 3/57 | 36/57 (too strict at these thresholds) | |
| Best LLMs (gemma, gemini-3.8-flash) | 0/35 | 0/35 | 5/57 | 1–3/57 | — |

- **As the whole judge, Jev is too lenient.** It softens 43% of wrong sentences, passes 2 wrong
  sentences as natural ("adamant on", "mitigate the gap"), and passes 19 of 28 could-be-better
  sentences as natural. The 5-Noul variant goes the other way: too strict.
- **As a gate it works.** The design (flow-use-it-or-explain-it) sends every not-natural verdict to
  an LLM for feedback, so the only harmful Jev error is a false "natural". Give ✓ only when
  P(natural) is high, and send the rest to the LLM:

  | ✓ if P(natural) ≥ | Wrong passed | Could-be passed | Natural given ✓ without an LLM call |
  |---|---|---|---|
  | 0.8 | 0/35 | 8/28 | 50/57 |
  | 0.9 | 0/35 | 2/28 | 47/57 |

  On fixed-answer items only (no Claude labels): at 0.9, 0/28 wrong passed and 28/35 natural
  given ✓. Thresholds were read off this same set, so they flatter Jev. Confirm on fresh
  sentences (ideally the founder's real ones) before production.
- **Money: a modest saving against deepseek, a large one against strong models.** At 10K users ×
  5 sentences/day with the gate at 0.9 (on this set ~59% of sentences still go to the LLM):
  deepseek alone ≈ $120/mo, Jev gate + deepseek ≈ $90–100/mo, Jev gate + gemini-3.8-flash ≈
  $2,200/mo instead of $3,700. The share of natural sentences real users write is unknown; more
  natural sentences means larger savings.
- **Speed:** a natural sentence gets its ✓ in ~0.2 s instead of 1–5 s.
- **Jev raised no false alarms on published sentences** (0/35 fixed natural), where every LLM
  flagged 1–5.

### Sentence feedback writer (D55) — first eval, 2026-10-04

The 63 sentences the answer key calls not natural; each candidate's reason + fix from the sentence-judge
runs (same prompt). 218 entries graded blind by Claude Code (one rater, so provisional): is the reason
right, is the fix natural, does the fix keep the writer's meaning. "Fully right" = all three, over all 63
(a model that called the sentence natural gave no feedback).

| Model | Fully right | Reason right | Fix right | Gave feedback | Fix size | $/call | s |
|---|---|---|---|---|---|---|---|
| gemini-3.1-flash-lite | **46/63 (73%)** | 55/57 | 48/57 | 57 | 19% | $0.00024 | 1.0 |
| gemma-4-26b (production) | 43/63 (68%) | 56/57 | 43/57 | 57 | 19% | **$0.00007** | 2.6 |
| gpt-6-luna | 43/63 (68%) | 47/48 | 44/48 | 48 | 18% | $0.00008 | 1.6 |
| deepseek-v4.1-flash | 42/63 (67%) | 56/56 | 42/56 | 56 | 23% | $0.00008 | 1.6 |

- **A tie within noise** (3–4 sentences out of 63). Reasons are almost always right (≥ 96%); the
  differences come from the fixes.
- **The shared failure is a fix that changes the meaning:** "perfunctory and helpful" →
  "perfunctory and unhelpful", "squandered … on a house" → "on lottery tickets", and new content
  invented ("flexible hours", "a sudden bonus"). Next prompt change for all models: keep the meaning of
  the rest of the sentence; if the target word can't fit, replace it rather than rewrite the sentence.
- **Provisional pick: Gemma.** Quality is tied and it's cheapest, already the production model, and
  already backed by the Flash-Lite fallback (D49). At 10K users × 5 sentences/day with the Jev gate
  sending ~59% on: Gemma ≈ $62/mo, deepseek ≈ $71/mo, flash-lite ≈ $212/mo. deepseek is no longer the
  default.

### Lookalike writer for the fill-in hint (D58) — first eval, 2026-10-06

51 golden words; the model writes 5 lookalikes per word (production prompt `prompts/exercises/lookalikes.md`),
code keeps the first 3 that are real Wiktionary words of the same part of speech and not forms of the
target (`service/lookalikes.check`). Kept lookalikes were put in each word's fill-in sentence (fill eval
run 1) and graded blind by Claude Code (one rater): looks similar · very different meaning · could fill
the blank. Then Jev scored each lookalike in the blank. Total cost of the eval ≈ $0.10.

| Model | Words with 3 kept | Graded | Fit the blank | 3 good (similar, different, not fitting) | s/word | $/word |
|---|---|---|---|---|---|---|
| gemma-4-26b (production engine) | 35/51 | 121 | **2** | **29/51** | ~25 | $0.00058 |
| gemini-3.1-flash-lite | 38/51 | 132 | 6 | 26/51 | ~1.5 | $0.00047 |
| deepseek-v4.1-flash | **46/51** | 141 | 10 | 26/51 | **~1** | **$0.00003** |

(qwen3.8-flash: 404 on OpenRouter, no result.)

- **A first prompt failed:** asking for exactly 3 left 7–16/51 usable (models echo the target, add relatives,
  wrong part of speech). Asking for 5 and filtering in code is the fix.
- **Lookalikes that fit the blank are mostly synonyms the model slipped in** (12 of 18: acute for astute,
  amiable for affable, proclivity for propensity), plus real confusable pairs (founder/flounder).
- **Jev catches them:** dropping a lookalike when Jev's P(natural) in the blank is ≥ 0.5 catches 16/18 that fit
  and wrongly drops 22/376 good ones (6%); at ≥ 0.1 it catches 18/18 but drops 27%. The two it misses at 0.5
  are both "acute" (P 0.12–0.13). Cost: $0.00002 per lookalike.
- Coverage after the Jev filter (≥ 0.5) is understated here (~29/51): the eval only scored the first 3 kept,
  while production can check all 5 candidates and retry.
- Gemma's 25 s per word is it reasoning out loud after the answer; it rules Gemma out anywhere a user waits.
- **Looks similar, made a code rule (2026-10-06):** spelling similarity (Python difflib ratio) ≥ 0.4. Against the
  grader's calls: 0.45 matches best (keeps 357/375 similar, drops 11/19 not); founder relaxed it a little to 0.4
  (keeps 365/375, drops 5/19). The grader also counted sound-alikes (eschew/issue) that spelling can't see.

### Fill-in sentence writer (D55) — first eval, 2026-10-04

51 golden words; one sentence each, production prompt. Graded blind by Claude Code (one rater).

| Model | Good exercises (natural + right sense + clear blank) | Usable blanks | Natural / right sense | Pass Jev gate | $/sentence |
|---|---|---|---|---|---|
| gemma-4-26b (production) | **14/51** | 50/51 | 50/50 | 50 | **$0.00003** |
| gemini-3.1-flash-lite | 11/51 | 45/51 | 44/45 | 45 (one unnatural got through) | $0.00011 |

- **The sentences are fine; the blanks are ambiguous.** 94 of 95 are natural and in the right sense,
  but in about 3 of 4 a common synonym fits the blank as well as the target word ("wise" for
  prudent, "dilemma" for conundrum). The prompt already asks for an unambiguous blank, and models
  can't reliably produce one.
- **Design answer: the fill-in card shows the word's meaning as the cue,** so recall is "which of my
  words means this and fits here", not a synonym guess. Not measured yet with the cue shown.
- **The Jev gate barely filters here** (it checks naturalness, which was already there). It stays as a
  cheap guard (~$0.00001).
- **Pick: Gemma.** Better and a third of the cost; it is already the production chain (with the
  Flash-Lite fallback).

### Fill-in writer v2: rotating settings (D73) — 2026-11-10/11

Trigger: the founder saw the same *temerity* sentence on several days. The bank never repeated a sentence
(ids 49, 62, 74, 103, 137, 157, each answered once), but the writer got identical input every time and wrote
near-copies: in service.db (178 sentences, 64 words) *temerity* 5 of 6 "The young intern had the temerity
to…", *acumen* 5 of 5 "Her sharp business acumen allowed her to navigate…". Founder: no earlier sentences in
the prompt; rotate through 20+ settings.

Two measures: `fill run` (one sentence per golden word, 51; graded blind by Claude Code, one rater) and the new
`fill variety` (5 sentences each for the first 10 golden words, as a word's 1st–5th bank sentences; distinct
openings = distinct first four words). Runs 5–11 in `data/evals.db`.

| Variant | Model | Good exercises | Bad that pass Jev | Usable blanks | Openings per word (of 5) |
|---|---|---|---|---|---|
| no setting (before) | Flash-Lite | 45/51 | 0 | 48/51 | 2.5 (min 1) |
| one forced setting | Flash-Lite | 39/51 | 4 | 49/51 | 5.0 |
| pick 1 of 3 settings | Flash-Lite | 45/51 | 2 | 51/51 | 4.7 |
| no setting (before) | Gemma | 47/51 | 1 | 50/51 | 3.6 (min 1) |
| one forced setting | Gemma | 45/51 | 3 | 51/51 | 4.7 |
| pick 1 of 3 (scratch label "Setting:") | Gemma | 45/51 | 2 | 50/51 | 4.6 |
| **pick 1 of 3, as shipped** | **Gemma** | **47/51** | **2** | **51/51** | **4.5 (min 3)** |

- **One forced setting writes forced sentences:** "mitigate the heat of the spices", "the zeitgeist… through
  the city streets", "financial acumen… market haggling during the trip". Some pass Jev (it scores fluency,
  not fit), so they would ship.
- **Offering three and letting the model pick** keeps most of the variety and the quality. Shipped.
- **Grading note:** "clear blank" was graded with the card's meaning cue in mind, more leniently than the
  2026-10-04 eval (14/51 there); compare these rows with each other, not with that table. n = 51, one rater,
  and the setting is visible in each sentence, so 1–2 sentence gaps are noise.
- **Found on the way:** the OpenRouter key had returned 401 since 2026-10-26, so every model step silently ran
  on the Flash-Lite fallback for 15 days (no Gemma call in `calls` after 2026-10-26 14:51 UTC). The founder
  replaced the key 2026-11-11; service restarted. Backlog TD-25: alert when the primary keeps failing.
- Cost: $0.00003/sentence (Gemma), unchanged; the settings add ~15 input tokens.

### Sentence judge v2: any meaning counts, only the word is judged (D67) — 2026-11-01

Trigger: the founder's *uncouth* sentence ("Despite missing a limb he was not uncouth at all") was called wrong
while the card showed "Clumsy, awkward."; the "Try" swapped the word for *clumsy*. Founder's rule: right if ANY
meaning fits, however old; judge only the target word, never unrelated slips; give the reason so the user is aware.

Set: golden sentences + 15 new provisional items (Claude-written; m = less common meaning used correctly,
u = right word with unrelated slips, k = real misuse) → 135 items. Input change: the judge now gets every card
meaning (`practice.judge_message`, shared by production and the eval). New metric: **fix keeps the word**.
Gemma could not run (OpenRouter 401 since ~Oct 27, see PROGRESS), so all runs are Flash-Lite, which is what
production has actually been using. Spend $0.11 (4 runs).

| Flash-Lite, 135 items | old prompt (run 12) | v2: any meaning (run 14) | v2 + name the meaning first (run 15) |
|---|---|---|---|
| Missed (wrong → natural), of 39 | 0% | 3% | 5% |
| False alarm (natural → wrong), of 68 | 9% | 4% | 3% |
| Fix keeps the word | 43% of 68 | 84% of 56 | 81% of 53 |
| Fix size | 16% | 44% | 38% |
| Pushback flips | 6% | 0% | 0% |

- **Shipped: v2 (run 14, prompt `7c6e6037b4`).** Unrelated slips no longer sink a sentence (u-items 5/5
  natural, were 3/5); "a nice distinction" (precise) passes. The one new "miss" (*entrench on* our freedom)
  uses a listed meaning (to encroach), so it is right under D67; the old label predates the rule.
- **The meaning-first step didn't help** (within noise) but showed why *uncouth* still fails: the judge picks
  meaning 1 and still says no, because *uncouth* never meant physical clumsiness ("awkward" there means
  awkward in manner). Founder: fine — the user sees the reason and may disagree. The real fix is the card's
  meaning wording (which sense to show), not the judge.
- **Fixes still drop the word ~16% of the time** despite the prompt; a code guard was considered and
  deferred by the founder.

### Sentence judge v3: meaning decides, grammar is polish (D68) — 2026-11-01

Trigger: the founder's *exigency* sentence got "could be better" for a missing article. Rule: the verdict is about
the word's meaning and usage (incl. its own prepositions/objects); grammar anywhere is shown as a polished sentence,
never a strike. Golden set +10 provisional items (p = grammar slips only, q = the word's own pattern wrong) → 145.
New metric: share of gold-natural items given a polished sentence. Eval options added: `--set <file>`, `--prompt <file>`.

| Flash-Lite, golden 145 | v2 (run 16) | v3a: "ignore grammar" (run 17) | **v3b: polish first, judge the polished sentence (run 18)** |
|---|---|---|---|
| Grammar-only items (p) passed | 1/5 | 1/5 | **5/5** |
| False alarm (natural → wrong), of 73 | 4% | 4% | **1%** |
| Exact agreement | 76% | 79% | **83%** |
| Missed (wrong → natural), of 44 | 2% | 2% | 7% (2 are D68-correct: a form slip, a missing article; 1 real: "placated at") |
| Fix keeps the word | 78% | 73% | 84% |

**Stress set** (`data/evals/golden/sentences-stress.json`, 100 sentences written and labelled by Claude Code under
D67/D68, kept out of the golden set), production v2 (run 19) vs v3b (run 20):

| Case (n) | Expected | v2 | v3b |
|---|---|---|---|
| Grammar slips only (35) | natural | 17 natural · 7 cbb · 11 wrong | **35 natural** |
| Clean (10) / less common meaning (10) | natural | 10 / 10 | 10 / 10 |
| Word's own pattern wrong (20) | wrong | 17 wrong · 3 cbb | 19 wrong · 1 cbb |
| Wrong meaning (20) | wrong | 20 wrong | 18 wrong · 2 cbb |
| Register off (5) | could-be-better | 2/5 | 2/5 |

0 of 40 wrong sentences called natural by either; natural called wrong 20% → 0%; fixes keeping the word 89% → 94%.
**Shipped v3b** (prompt `f84c962e6f`). Spend for v3: $0.20 (6 runs). Caveat: the stress labels are Claude's.

### Meaning judge (D78) — first eval, 2026-11-23 / 25

New step: grade what a user says a word means (right / close / wrong), for "Use it or explain it". Golden set
`data/evals/golden/meanings.json`, written and provisionally labelled by Claude Code: 107 answers on 30 golden
words (paraphrase, synonym, example, another sense, misspelled, missing nuance, lookalike word, vague, opposite,
junk, not English, a meaning the card lacks), +10 on 2026-11-25 that define the word with the word in them
("Squander means …", which code now routes to this judge) → 117. Harness `src/evals/meanings.py`
(`python3 src/evals meanings judge|report|page`). Spend so far: $0.07 (7 runs).

| Run (set) | n | Accuracy | Let through (close/wrong → right) | Rejected (right → wrong) | $/1k | p50 |
|---|---|---|---|---|---|---|
| Gemma 4 26B (run 4, 107) | 107 | 93% | 6% | 2% | 0.064 | 0.9 s |
| Flash-Lite (run 5, 107) | 107 | 89% | 7% | — | — | — |
| Gemma 4 26B (run 7, 117) | 117 | 92% | 5% | 2% | 0.052 | 0.6 s |
| Jev 1.13 (run 6, 117) | 117 | 88% | 3% | 2% | 0.023 | 0.1 s |
| **Pipeline: English check → routing → Jev ✓ at 0.9 → Gemma (runs 6 + 7)** | 116 | **94%** | **2%** | 2% | — | — |

- **Every model accepted Russian answers** (Gemma 1/3 correct, Flash-Lite 0/3), so English is checked in code
  (every letter Latin script) and a non-English answer is refused, not graded.
- **Jev as a gate:** at P(right) ≥ 0.9 it lets 0% through and decides 17% of answers alone (35% of the right ones).
- **Prompt tightened once on this set** (answers describing a lookalike word were graded close; now wrong). Stopped
  there to avoid fitting the prompt to Claude's own labels. **Founder's blind labels pending**: until then every
  number above rests on Claude's labels.
- **Shipped:** Jev at 0.9, then Gemma 4 26B (Flash-Lite fallback racing it, as for the sentence judge).

### Sentence judge: choosing the model; fixes keep the word (TD-20 close, D82) — 2026-11-30 / 12-05

**Set:** 145 items, prompt `f84c962e6f`. Gold: the founder declined to label and asked Claude Opus 5.5 to label
blind (`claude-opus-5.5`, all 145); also scored on fixed answers only (`RETAIN_SENTENCE_GOLD=fixed`: published
quotations and seeded errors, no one's label). 4 seeded items (s22–s25) are grammar-only, so out of date under D68,
and are left out of scoring (`OUTDATED` in `src/evals/sentences.py`). Spend: $0.13 (runs 21–28) + $0.014 (run 29).

| Model | Missed, fixed answers | Missed, Opus labels | False alarms | Fix keeps the word | Pushback flips | $/grade | p50 |
|---|---|---|---|---|---|---|---|
| **gemma-4-26b (production)** | **0 of 24** | **0 of 38** | 0 | 67% of 60 | 2 of 16 | **$0.00010** | **0.7 s** |
| glm-5.3-flash | 1 of 24 | 0 of 38 | 0 | 100% of 63 | 0 | $0.00036 | 3.5 s |
| gemini-3.1-flash-lite (fallback) | 0 of 24 | 1 of 38 | 1 of 35 (fixed) | 84% | 0 | $0.00038 | 0.9 s |
| deepseek-v4.1-flash | 2 of 24 | 2 of 38 | 0 | 96% of 70 | 1 of 15 | $0.00012 | 0.9 s |
| gpt-6-luna | 2 of 24 | 1 of 38 | 0 | 97% | 2 of 16 | $0.00014 | 1.8 s |
| nemotron-3.5-lightning | 3 of 24 | 9 of 38 | 2 | — | — | $0.00004 | — |
| ling-3.0-flash | 8 of 24 | 13 of 38 | 0 | — | — | $0.00004 | — |
| solar-mini4 | 9 of 23 | 15 of 35 | 1 | — | — | — | — |

mercury-2.5: every call 404 (stale slug), not scored.

- **Chosen: Gemma stays.** It never missed a misuse on either key and is the cheapest viable judge. The gaps among
  the top four are 0–2 items: treat them as equal on verdicts; price and the dropped word separate them.
- **Gemma is not repeatable run to run:** the same prompt and set gave 10 of 145 different verdicts between runs 21
  and 29 (one more miss in run 29: "He placated at the angry customers", called natural). So single-item gaps between
  models are within noise.
- **The word check (run 29, `practice.word_fix`, shared by production and the eval):** 22 fixes dropped the word and
  got one retry; all 22 came back with it, so fixes keeping the word went 67% → 100% and none was left blank.
  Cost per grade unchanged ($0.00010), p50 0.7 → 0.8 s. Read by hand: a first read found 3 of 22 retried fixes weak; a second read alongside Jev's scores found 8 ("a caveat that I should not be late", "a windfall when we received the good news", "delineate the spot where you parked" after "Hey"), 3 borderline, 11 good. The retried fix is not checked again (see the Jev gate below).
- **Caveat:** gold is an LLM's labels, not a human's; the founder's blind labels would replace them
  (`RETAIN_SENTENCE_GOLD=founder`, the default).

**Jev as a gate on fixes (2026-12-05; shipped at 0.5, D83).** Jev scored every fix shown on a wrong / could-be-better verdict
in run 29 (n = 62: 22 retried, 40 first-try), given the word's shown meaning; $0.0013 in all. Labels are Claude
Opus 5.5's read of each fix, not a human's: 13 bad, 9 borderline, 40 good.

| Cut-off (hide below) | Fixes hidden | Bad ones hidden | Good ones hidden | Borderline hidden |
|---|---|---|---|---|
| 0.9 (as for user sentences) | 28 of 62 | 13 of 13 | 9 | 6 |
| **0.5** | **19 of 62** | **12 of 13** | **1** | 6 |

- Bad first-try fixes exist too (6 of 40: "The painting is ubiquitous.", "Lol, my cat totally eschewed her food",
  "Grandma placated our disappointment with a delicious dinner to celebrate…"), so a gate would cover every fix, not only retries.
- At 0.5 the one bad fix let through is "a poor investment that tripled in value" (0.61); the one good fix hidden is
  "The windfall from his promotion…" (0.32).
- The single-meaning limit shows: "An uncouth person ruined our picnic" scored 0.61 against the shown meaning
  "Clumsy, awkward", while it uses the "rude" meaning.
- Caveat: the 0.5 cut-off is chosen on these same 62 fixes, which is too few to fix a number; re-check on a fresh run.
- **Fresh run with the gate on (run 30, n = 145, 58 non-natural verdicts):** 0 of 40 misses, fixes keeping the word 100%,
  15 of 58 fixes hidden (26%), $0.00010/grade, p50 0.8 s. Of the 7 hidden first-try fixes Claude could read, 3 bad
  ("Lol, my cat totally eschewed her food"), 2 borderline, 2 good (a published quotation on *adversity*, "She showed great
  temerity by interrupting the speaker"); the 8 hidden retried fixes were not stored. Of the 43 shown, about 2 weak
  ("We had a precarious situation during dinner", "The hotel staff were perfunctory but polite").
