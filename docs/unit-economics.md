# Unit economics: every model call

What the service spends on models, per user action. The aim is to know the variable cost
per reader before monetization is decided (PRD P2). Extend this file when a model step is
added or changed, and re-run the figures when real users arrive.

**Source and sample.** Every model call is logged in the service's `calls` table
(`data/service.db`). The figures come from a snapshot taken 2026-12-14: **4,333 calls, $0.52
in total, from 2026-09-25 to 2026-12-14, 2 user accounts**. In practice the only user is the
founder, so every per-user figure below is **n = 1**. Costs are the provider's billed price
when it returns one; otherwise they are computed from token counts (`db.record_calls`).
Jev is TypeSafe's scoring model, charged per input token, with free output.

## Kept on the word, shared by every reader

These are paid once per word, ever. The cost per reader falls as readers grow.

| Trigger | Purpose (`calls.purpose`) | Model | ~Cost / call | Stored in |
|---|---|---|---|---|
| Save a word; open a card or preview a synonym whose examples are missing; Explore pre-writes the top 2 deck cards | `card` (example sentences, first 5 meanings) | Gemma 4 26B | $0.0001 | `senses.examples` on the shared `lexicon` card |
| Save a word that isn't in Wiktionary | `card` (a model-written card) | Gemma | $0.0001 | `lexicon` with `source='model'` (none so far) |
| Practice needs a fill-in for a word you've seen every bank sentence of | `fill-sentence` + a Jev naturalness check | Gemma + Jev | $0.00008 a try, ~2 tries per kept sentence | `practice_sentences` bank (D60); `sentence_views` tracks who saw what |
| Save a word (after the reply), once per headword; a one-off backfill | `anatomy` (how the word is built, D103) | deepseek-v4.1-flash | $0.0001 (no call when Etymikon has no parts: 86 of 271 cards) | `lexicon.anatomy` on the shared card |
| First Hint ever on a word | `lookalikes` | deepseek-v4.1-flash | $0.0002 | `lookalikes` table |
| Discover's taste order: your words that aren't in the pool | `discover-embed` | BGE via OpenRouter | tiny | `word_vectors`, keyed (model, text) |
| Discover pool build (offline, once) | labels, origins, embeddings | various | not in the ledger, not verified | `data/discover/` |

Notes:
- Explore writes examples for the top 2 cards **even when the reader skips the word**
  (`ios/RetAIn/App/ExploreView.swift`). The cost is one-time per word and bounded by the pool's size.
- Looking up a word in the reader costs nothing. Only saved words are highlighted, and their
  cards already have their examples. Loading the Discover deck (`GET /v1/discover/next`) and
  dictionary search are not model calls.

## Kept for one reader only

| Trigger | Purpose | Model | Cost | Stored in |
|---|---|---|---|---|
| Share a page to RetAIn | `generate` + `qc` + `fact` (+ `repair`) | Gemma (fallback gemini-3.1-flash-lite) | **$0.0021 per piece on average, $0.020 at most** (n = 163 pieces, 3.7 calls each) | `pieces`; reopening a piece is free |
| Hint in a fill-in | `hint-check`: Jev scores each lookalike in this sentence | Jev | $0.00002 × up to 3 | the day's `practice_sets` only |

Pieces are never shared: two readers sending the same URL pay twice. The hint check runs
against a sentence from the shared bank, so its result could be keyed by sentence and shared.
At $0.00002 a call, that isn't worth building yet.

## Thrown away (single use by nature)

| Trigger | Purpose | Model | Cost |
|---|---|---|---|
| "Use it or explain it" answer (D78) | `feedback` or `meaning`, + Jev checks (`judge-jev`, `fix-jev`, `meaning-jev`) | Gemma + Jev | ~$0.00015 per answer |
| A typed word that isn't in the dictionary (D96) | `spelling` + `spelling-jev` | Gemma + Jev | ~$0.00004, not cached (typing the same misspelling again pays again) |
| Fill-in check, hangman | none (code) | none | $0 |

## Cost per reader (snapshot 2026-12-14, n = 1 real user)

- **Per active user-day:** $0.0061 on average (n = 82 user-days), $0.055 on the heaviest day.
- **Last 30 days:** $0.10 over 40 user-days. **Practice is about 61%** (fill-sentence 19%,
  Jev checks 15%, feedback 12%, hint-check 10%, lookalikes 4%). **Reading is 35%**
  (generate 23%, qc 7%, fact 5%). Cards are 4%. With one user, none of the shared practice
  outputs have been reused yet, so practice's share is at its worst case.
- **Per month:** about $0.20 for a daily reader. The heaviest day, every day, would be about
  $1.65. The cap of 30 pieces a day (`RETAIN_DAILY_CAP`) bounds the worst case at about
  $1.80 a month on average-sized pieces.
- **For comparison:** Apple's 15–30% commission on a $5/month subscription is $0.75–1.50.
  At current prices, the variable model cost is smaller than Apple's cut.

## What these figures leave out

- **Fixed costs:** the Mac mini as the server (it won't scale), hosting, the Apple
  Developer Program ($99/yr, D39), TypeSafe and OpenRouter accounts. These will dominate before
  model cost does.
- **A typical reader:** these are the founder's habits, not a typical reader's.
- **The offline Discover build cost** (see above).
- **Price changes:** Gemma's price on OpenRouter can change. Re-check against `data/evals/models.json`.

## Re-running the figures

Snapshot the database first (never query the live file while the service writes to it):

```sh
sqlite3 data/service.db ".backup /path/to/scratch/service.db"
sqlite3 -header -column /path/to/scratch/service.db "
SELECT purpose, COUNT(*) n, ROUND(SUM(usd),4) usd, ROUND(AVG(usd)*1000,3) avg_milli_usd
FROM calls GROUP BY purpose ORDER BY usd DESC;"
```

Per piece: group by `piece_id`. Per user-day: group by `user_id, day`.
