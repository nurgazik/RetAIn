# Pipeline Architecture Notes

Technical counterpart to PRD §4 (Feed mechanics). Product concepts live there; this file
records the implementation patterns so the build follows the agreed skeleton. The PoC
exercises this exact skeleton at toy scale — nothing is thrown away at MVP graduation.

## Pipeline stages (classic ETL shape)

```
ingest (per-source fetchers, on schedule)
  → candidate store (pool per source)
    → select (digest assembly: one pass per slot, per user)
      → generate (LLM rewrite: shared core prompt + per-source wrapper)
        → QC (words present/marked? natural? facts preserved?) — regenerate on failure
          → render (HTML digest; MVP: app payload)
```

Each stage is independently runnable and testable. Fetchers know nothing about users;
assembly knows nothing about HTML.

## Candidate store + served ledger

- One small DB (PoC: **SQLite**, single file in `data/`).
- Every item has a **stable ID** (canonical URL or source-native ID) — the dedup key.
- Item lifecycle states: `fetched → selected → served` (+ `rejected` for QC/taste-filter
  discards, kept so we don't re-fetch and re-reject forever).
- The **served ledger is permanent** and per-user (PoC: single user). Assembly only ever
  picks unserved candidates.

## Idempotent daily builds

"Build digest for 2026-07-23" run twice yields the same digest, not a second one — the
build is keyed by (user, date) and re-runs read stored state instead of re-deciding.
This is the single biggest debugging-pain saver; keep it from the first script.

## Policy-driven slots

Slot definitions (source preference order + fallback ladder + count) live in config, not
code. News slot example: VOA today → VOA yesterday-unserved → Wikinews/Global Voices →
swap slot for evergreen/generated. Adding a source = one fetcher + one policy line.

## Data model vocabulary (agreed 2026-07-25)

Six entities. Content state is global; everything about a user's relationship to
content is per-user.

| Entity | Key fields / states |
|---|---|
| **ContentItem** (pantry, global) | `bucket`: fresh \| evergreen \| calendar; `status`: fetched \| rejected (taste filter only); full text captured at ingest |
| **Exposure** (per user↔item; the served ledger, upgraded) | `offered` (placed in an edition; zero signal if never scrolled to) → `seen` (viewport impression, counted) → `opened`; plus `bookmarked` (Saved shelf, cap 10). Seen-not-tapped applies a ranking penalty; retired for that user after 2–3 ignored impressions. Offered-never-seen: freely re-offerable |
| **GeneratedPiece** (per user, permanent — My Reads) | rewrite text, generated_at, model, source item ref. Distinct from ContentItem: one article can yield different rewrites for different users/words |
| **Word** | `status`: learning \| retained \| archived. learning↔retained reversible (reactivation re-enters scheduler with dense exposure); archived = soft delete (old pieces still reference it). Scheduler stats (times_served, times_revealed, last_served_at, interval) are fields, not statuses |
| **WordServing** (word↔piece join) | which words were embedded in which generated piece — powers highlighting (color by *current* word status, D24), exposure counts, scheduler |
| **Edition** | which items were offered to which user on which date + batch number — makes daily builds idempotent and auditable |

iOS impression tracking: standard viewport callbacks (~50% visible ≥1s). App-open and
scroll-depth telemetry from day one; usage decisions deferred (personalization parked).

## Dedup tiers

1. **Exact:** stable-ID check against store + ledger (PoC: this is enough for evergreen).
2. **Near-duplicate news (PoC):** cheap title-similarity check.
3. **Semantic (product scale):** embedding similarity between candidates and recent
   served items. Standard recommendation-system kit; explicitly deferred.

## PoC stack decisions

- Python scripts, no framework; SQLite; manual/cron daily run.
- LLM calls: Haiku-class for rewrites (PRD D5); QC pass as a second cheap call.
- Output: static HTML file with `<mark>` highlights + hover/tap definition reveal.

## MVP-scale notes (recorded, not built)

- Overnight batch generation bucketed **per user timezone** (PRD D13) — implies a
  per-user "digest date" concept, not one global daily run.
- Generate only for recently-active users (PRD D4).
- Batch API for 50% token cost reduction.

---

# PoC 2 → MVP: the transform service (M1) — ACCEPTED (D38) and BUILT 2026-09-24

Everything above describes the digest pipeline (PoC 1). Under D34 the ingest → store →
select half is retired; generate → QC → render and the served ledger carry over. This
section describes the hosted service the iOS app and its extensions call (backlog M1,
PRD §8 "Service"). Built in `src/service/` (config, db, auth, engine, app); runs as the
launchd agent `com.retain.service` on port 8585, public HTTPS via Tailscale Funnel at
https://rays-mac-mini.tailb493b3.ts.net. The "done when" list at the bottom is fully met
(2026-09-25/26): curl and the iOS app exercise every route over HTTPS; Sign in with Apple
verified with the founder's account; every model call has a `calls` row with USD and ms.

## What it is

One small HTTP service that owns three things: **who the user is**, **their words**, and
**the transform**. The phone never holds an LLM key; the extension sends text, the service
sends back a piece. Same engine code as today (`generate.py`), wrapped in an API.

```
iOS app / share ext / Safari action
   │  Sign in with Apple → session token (stored in the app-group keychain, shared by app + extensions)
   ▼
POST /v1/transform {text, title?, url?, source}  → {piece_id}         (returns at once)
GET  /v1/transform/{piece_id}/events   (server-sent events: received → generating →
                                        checking → repairing → done + piece JSON)
GET  /v1/pieces, GET /v1/pieces/{id}          My Reads
POST /v1/pieces/{id}/taps {word}               tap = "didn't remember"
GET/POST/PATCH /v1/words                       list, capture (+ word-card enrichment), lifecycle;
                                               PATCH takes status and/or the user's note (D59);
DELETE /v1/words/{id}                          soft delete (D62): status 'deleted', hidden everywhere
```

The "working the magic" moment is the events stream: the sheet shows each phase as it
happens, and the piece arrives only after QC, the fact judge and any repair finish (D29).

## Decisions proposed (what / why / standard practice?)

| Area | Proposal | Why | Standard? |
|---|---|---|---|
| Language + framework | **Python + FastAPI + uvicorn** | Reuses `generate.py` unchanged; FastAPI gives auth dependencies, request validation and SSE streaming in a few lines. Alternative: keep the stdlib `http.server` (zero deps, but auth/streaming/validation by hand). | Yes — the default Python API stack. **New dependency: needs your ok.** |
| Hosting, option A | **The Mac mini, exposed with Tailscale Funnel** — a public HTTPS URL on the ts.net domain, free, no other hosting bill. The Mac is already the always-on appliance; the launchd agent already restarts the server. | Free, available today, and HTTPS from the start (which also ends the "Limit IP Address Tracking" problem). Enough for the founder plus ~5 TestFlight readers. Risks: home network, one machine, no isolation. | Common for solo MVPs; not for a public launch. |
| Hosting, option B | **Fly.io, one shared-CPU machine with a persistent volume** (≈ $3–5/month). | Proper host with HTTPS, secrets, logs, restart on crash; same Docker image later scales. | Yes. **Costs money: needs your ok.** |
| Recommendation | **A now (M1–M9), B before anyone outside TestFlight.** The code is identical; only the deploy target changes. | | |
| Database | **SQLite on the single machine**, new tables: `users`, `words` (per user, status + servings + the user's own `note` (D59): private, never sent to a model), `pieces` (per user, body, offered/placed), `events` (impressions/taps), `calls` (every model call: purpose, tokens, USD). Nightly file backup (Litestream or a cron copy). Move to Postgres only when there is a second machine. | We already run SQLite; one writer, small data. | Yes for single-node MVPs. |
| Auth | **Sign in with Apple** → server verifies Apple's identity token once → issues its own session token (JWT, long-lived, revocable). App and extensions share it through the app-group keychain. | Required by App Store rules when any third-party sign-in exists; gives a stable user id with no passwords. | Yes. |
| Streaming | **Server-sent events** for phases; piece JSON at the end. | Simpler than WebSockets, works through any proxy, trivially consumed by `URLSession`. | Yes. |
| Cost control | Per-user daily transform cap in config (e.g. 30) + the `calls` table from day one. | Every transform costs ~$0.003; a cap protects against runaway cost before monetization (P2) exists. | Yes. |
| Secrets | Gemini/Anthropic keys in the host environment only (`.env.local` today; Fly secrets later). | Keys never ship in the app. | Yes. |
| Word ordering | Server-side sort: fewest lifetime servings first, per user (D32 minus intervals). | D34. | — |

## What changes in the repo

- `src/service/` (new): `app.py` (routes), `auth.py`, `db.py` (schema + migrations),
  `engine.py` (thin wrapper around `generate_piece` with a per-user word list), `sse.py`.
- `generate.py`: reads the word list from a parameter instead of `data/words.json`
  (today's file becomes the founder's seed list on first sign-in).
- `serve.py` keeps running as-is until the app exists, then retires.
- `requirements.txt` (new): fastapi, uvicorn, python-jose or pyjwt (Apple token
  verification), sse-starlette or hand-rolled SSE.

## Not in M1

Monetization (P2), word-card enrichment prompt tuning (M5), push notifications, Android,
multi-region, admin UI. Rate limits beyond the daily cap.

## Done when

`curl` can sign in with a test token, add words, post a transform, watch the events stream
end with a piece, list pieces, and record a tap — all on HTTPS from the phone via the
Funnel URL — and every model call has a row in `calls` with a dollar figure.

# Sharing on the phone (D45–D47, 2026-09-27/28)

Everything a user shares reaches the transform through one pipeline in
`ios/RetAIn/Shared/Sharing/`, used by both the share extension and the Safari action:

```
host app ─► ShareInput (what arrived: text / link / Safari page-script results)
              │  a link sent as text is promoted to a link (Facebook does this)
              ▼
           ShareRouter ─► asks SourceReaders in order; the first to claim the share reads it
              │   Selection → SafariPage → PlainText → Reddit → Facebook → X → WebPage
              ▼
           ShareRead (text, title, url, header fields, extractor, notice)  or  a message
              ▼
           SheetView → POST /v1/transform (meta carries reader + extractor for diagnostics)
```

- **Strategy pattern:** one `SourceReader` per source (`Readers/`), so a source's quirks stay
  in one file; a new source is one file plus one line in `ShareRouter.readers`.
- **PageLoader:** a hidden WKWebView with no cookies. It polls the reader's own "ready" test
  rather than trusting the first load (Reddit serves a script check page first). No login is
  available, so paywalls, private groups and friends-only posts can't be read, and each reader
  explains that in its own terms.
- **X** blocks embedded web views (redirect to `x-safari-https://`), so `XReader` uses X's
  oEmbed endpoint and no web view; long posts arrive cut and the sheet points to Safari.
- **Links are never fetched by the server.** The phone reads the page; the server only ever
  receives text.
- Tests: `ios/RetAIn/Tests/SharingTests.swift` (saved pages per source; opt-in live links with
  `TEST_RUNNER_RETAIN_NET_PROBE=1`).


# Word cards from Wiktionary (D48, UX-4) — built 2026-09-27

Flow diagram: `diagrams/flow-save-a-word.md`. Source research: `docs/content-sources.md`.

## What it is

When a word is added, the service builds its card once and shares it with every later user
who adds the same word. The dictionary provides facts (meanings, part of speech, labels,
pronunciation); the model writes 2–3 modern examples per meaning. Words the dictionary lacks
are checked by the model; words nobody recognises are saved privately as unverified.

## Decisions proposed (what / why / standard practice?)

| Area | Proposal | Why | Standard? |
|---|---|---|---|
| Dictionary storage | **Separate read-only SQLite file `data/dictionary/wiktionary.db`**: one row per lowercase headword → trimmed JSON (senses, tags, examples, form_of/alt_of, IPA, audio URLs). Built once by `python -m service.dictionary build <dump.jsonl>`; gitignored; rebuilt when we refresh the dump. | Reference data is not app state: rebuilt wholesale, never written by the service, keeps `service.db` small and its backups cheap. Lookup is one indexed read (ms). Scanning the 3.3 GB file per capture takes 33 s. | Yes — a read-only reference DB beside the app DB. My design for the exact layout. |
| Shared card tables | **`lexicon`** (id, headword UNIQUE, source `wiktionary`/`model`, ipa JSON, wiktionary_url, dump_date, created_at) and **`senses`** (id, lexicon_id, ord, pos, gloss, tags JSON, examples JSON, examples_by `model`). No user ids in either. | Senses as rows so a user's word can later point at the meaning they chose (deferred); examples as a JSON list inside the sense because they are always read together. | Yes (shared reference + per-user rows). Layout my design. |
| Per-user words | `words` gains **`lexicon_id`** (nullable). **Unverified** = no lexicon entry and empty definition; `learning_words` skips them, so they never reach rewrites. | Keeps personal state (status, added, servings) where it is; one pointer to the shared card. | Yes. |
| What the engine and pop-ups read | **Founder (2026-09-27): the rewrite model and QC judge get the bare word** — they know its meanings; a narrow definition would steer them. Switch `RETAIN_ENGINE_DEFS` (`generate.DEFS_IN_PROMPT`), default on until the golden-set eval (`src/evals run … --no-defs`) clears it. **Pop-ups are the card in a native bottom-half sheet**, not `data-def`. `words.definition` = the card's first meaning (widget line, legacy pieces); the founder's test words were rebuilt too. | The model already knows the word; the pop-up shows every meaning. | Founder decision. |
| Model call | One call per new word (`purpose="card"`, production model chain). Found in Wiktionary: numbered meanings in, `{"examples": {"1": [...], ...}}` out, capped at the first 5 kept meanings. Not found: `{"real": bool, "pos", "definition", "examples"}`. | Bounded cost (~$0.0001/word); one round trip. | Yes. |
| Failure handling | Capture never fails because of the model. Wiktionary word + model error → saved without examples (filled by the next backfill run). Not found + model error → saved unverified. | Today a failed call means no word saved. | Yes. |
| Pronunciation | IPA text from Wiktionary (99% of the 235). **Sound: Apple's on-device speech (`AVSpeechSynthesizer`) for v1**, Wikimedia recordings later. CMUdict not wired (2 gaps). | Recordings need per-file credits (speaker + licence) and a network fetch; `.ogg` doesn't play on iOS, only the `.mp3` copies. Speech is free, offline, no credits. | My call; easy to swap. |
| API | `GET /v1/words` and `POST /v1/words` rows gain `card` (headword, source, ipa, senses[{pos, gloss, tags, examples}], wiktionary_url) and `unverified`. Old fields unchanged. | The app, widget cache and share extension already consume this row; additive fields keep old app builds working. | Yes (additive API change). |
| Backfill | `python -m service.dictionary backfill`: link the 235 existing words to cards, write examples. Idempotent; re-run fills gaps. | ~235 model calls, a few cents. | Yes. |
| Rarity (D61, 2026-10-29) | `lexicon.zipf`: wordfreq's Zipf score of the word family (the headword + the inflections Wiktionary lists for it), computed in `_insert_lexicon`; older cards scored on service start (`rarity.backfill`). The API card gains `rarity {zipf, band}`; bands live in `src/service/rarity.py` (`BANDS`), labels and dots in the app (`Rarity`). | A property of the word, not the user: shared like the rest of the card. Local data, ~5 ms a word, no model. | Yes (frequency bands, as in Collins). Thresholds agreed with the founder. |
| Attribution | Card footer "Source: Wiktionary" linking the entry; "Examples written by AI"; "Written by AI" badge for model-sourced cards; "Unverified" badge. | CC BY-SA requires the link; honesty about what the model wrote. | Yes. |

## What changes in the repo

- `src/service/dictionary.py` (new): build the reference DB, `lookup(word)` (follows form_of /
  alt_of, drops archaic/obsolete/rare/dated), `build_card(con, word)` (the flow in the diagram),
  `backfill`.
- `src/service/db.py`: `lexicon`, `senses` tables; `ALTER TABLE words ADD COLUMN lexicon_id`;
  `learning_words` skips unverified.
- `src/service/app.py`: `add_word` calls `dictionary.build_card` instead of the inline model
  call; list/add return `card` + `unverified`.
- `ios/RetAIn/Shared/API/Models.swift`: optional `card` + `unverified` on `Word` (optional so
  the widget's cached `words.json` still decodes). `WordCardView`: meanings in order with
  examples, IPA + speak button, credits, badges, status buttons. `WordsView`: unverified
  badge, opens a word from `retain://word/<id>`. Reader: a highlight tap records the tap and
  opens the card in a bottom-half sheet (the word is scrolled into the top half first).
  Widget: first meaning + "+N more meanings"; tapping it opens that word (chevron advances).
- Lookup rules learned while building (`dictionary.lookup`): follow Wiktionary's first sense
  when it is an inflection / variant / misspelling (ran → run, ubiquitious → ubiquitous)
  unless the word has an adjective/adverb or ≥2 meanings of its own (protracted, scathing,
  better stay); drop proper names ("Ran" the surname); if the archaic filter would empty a
  card (fraught: a heading note tags every sense obsolete), keep every sense.
- Tests: `tests/test_dictionary.py` with a 5-entry fixture dump (found, via lemma, via
  spelling, not-found-real, not-found-fake) and a stubbed `G.call_model`; iOS
  `WordsStoreTests` decode an old cached list without `card`.

## Not in this build

Choosing the meaning the user intended (sentence context), feeding all meanings to the
engine (needs `src/evals` first), Wikimedia audio, CEFR levels, typo suggestions at capture.

## Done when

Adding a word already in the shared list makes no model call (verified in `calls`); a
Wiktionary word shows its meanings in Wiktionary order with IPA and examples; a made-up word
is saved unverified and never appears in a rewrite; the 235 existing words have cards; all
service and iOS tests pass; the card renders on the founder's phone.

# The user's day (D51) — agreed and built 2026-09-30

Flow diagram: `diagrams/infra-user-day.md`. Replaces the stopgap TD-17 fix (one service-wide
`RETAIN_TZ`), which stays as the fallback.

## What it is

"Today" is a first-class concept, defined per user. The cap, "spent today", the widget's
words and any future daily content (quizzes and exercises are a separate, open discussion)
all read one value: the user's **day key**, their local date as a string (`2026-09-30`).
Days start at **4 am local time**. One server function decides the day; every row is stamped
with it when written.

## Decisions (what / why / standard practice?)

| Area | Decision | Why | Standard? |
|---|---|---|---|
| Timestamps | Stay UTC (`db.now()`), unchanged | Ordering and durations stay correct everywhere | Yes, universal |
| User's timezone | IANA name (`America/Toronto`) sent by the app on every request as `X-Timezone`; saved on `users.tz` when it changes; invalid names ignored | The request uses it at once; the saved copy lets the server act without a request (pre-build a day's set, a notification at 8 am local). Offsets (`-07:00`) break twice a year with daylight saving | Yes (Duolingo: mobile use updates the streak time zone) |
| Day boundary | **4 am local** (`DAY_STARTS_HOUR = 4`, service-wide) | A session past midnight stays one day. Bonus: daylight-saving switches happen at 2 am, so the boundary never lands in a skipped or repeated hour | Yes in spaced-repetition apps (Anki's default); Duolingo uses midnight. Founder's call |
| Day key stored on rows | `day TEXT` on `pieces`, `calls`, `events`, `words`, set at write time by one helper; indexed `(user_id, day)` | History stays as lived when the timezone changes; "user X, day Y" is an indexed lookup; SQLite can't convert named timezones (checked: `datetime(…,'America/Los_Angeles')` → NULL), so grouping by local day in SQL needs the stored key; (user, day) is the natural unique key for daily content | Common (a stored local date beside UTC); applying it to every table is my design |
| Never go back | `users.last_day`; the day is `max(computed, last_day)` | A flight west can't replay yesterday (fresh cap, second set). Cost: after flying west a day runs longer than 24 h | My design, founder-approved as the simpler rule |
| Who decides | The server, for everything it stores or limits. `/v1/me` returns `day`, `next_day_at` (UTC) and `tz`. **Built differently from the proposal:** the widget applies the same 4 am rule on the phone (`WordsStore.dayKey`) instead of reading the server's day — it must switch at 4 am with no network and no app launch, and the two differ only in the rare never-back case (after a flight west the widget may show the new local day's set while the server still holds the old day) | The cap is a cost control; a phone's clock is user-settable. The widget only shows words, so no cost or data depends on its day | Yes |
| Daily content (future) | Built on first open of a new day, stored under `UNIQUE (user_id, day)`; overnight pre-building only if push notifications arrive | Nothing generated for inactive users; a repeated build is harmless | Yes (on-demand, idempotent — same idea as D15's daily builds) |
| Fallback | No header and no saved timezone → `RETAIN_TZ` (default America/Los_Angeles) | Old app builds and curl keep working | — |

## What changes in the repo

- `src/service/db.py`: `users.tz`, `users.last_day`; `day` + `(user_id, day)` index on
  `pieces`, `calls`, `events`, `words` (added with `ALTER TABLE`, default `''`);
  `resolve_day(con, user, tz_name)` (called by `auth.current_user`, so every route has
  `user["day"]`) replaces `local_period`; every insert passes the day; `record_calls` requires
  `day=` (engine calls use the piece's day, dictionary backfill `server_day()`).
  Backfill: existing rows get their day from the UTC stamp in America/Los_Angeles with the
  4 am rule (only the founder's and the dev accounts exist).
- `src/service/auth.py` / `app.py`: read `X-Timezone`, save it if new and valid; the cap and
  spend queries become `day = ?` (month: `day LIKE '2026-09%'`); `/v1/me` adds `day`,
  `next_day_at`.
- `ios/RetAIn/Shared/API/RetAInClient.swift`: send `X-Timezone: TimeZone.current.identifier`
  on every request (app, extensions, Siri intent all use this client).
- `ios/RetAIn/Shared/Store/WordsStore.swift` + `Widget/TodaysWordsWidget.swift`: `dayKey` uses
  the 4 am rule; the widget's next set is scheduled at `nextDayStart()` (next 4 am) instead of
  midnight.

## Not in this build

Quizzes and exercises (separate discussion), per-user choice of the 4 am hour, push
notifications, streaks.

## Done when

Tests: an 8 pm Pacific read and a 1 am read count toward the same day; 4 am starts a new
one; a Toronto header gives Toronto's day; an invalid header is ignored; flying west never
moves the day back; no row is written with an empty `day`. The widget on the founder's phone
shows the same day's set as `/v1/me`. All service and iOS tests pass.


# Streaks and stats (D74) — built 2026-11-15

Research: docs/streaks-stats-research.md. Diagram: diagrams/infra-streaks-and-shown.md.

**Principle:** facts are stored once and never changed; every stat is worked out on request.
Server-decided changes have their own logs; everything the phone reports goes in one `events` table.

**Tables**
- `practice_attempts` (existing, now the review log): + `box_before`, `box_after`, `due_after`,
  `sentence_id`, `seconds`. The answer and the schedule change (`words.box`, `due_day`) are written in
  one transaction (`practice.record`). Rows before 2026-11-15 have NULL before/after.
- `word_log` (new): `kind` added | saved-again | retained | learn-again | deleted, status and box before
  and after, written in the same transaction as the change (`stats.log_word`). Older words got an
  `added` row from their save date; earlier status changes weren't kept.
- `events` (rebuilt): `client_id` (unique; the phone's id), `kind` tap | open | shown, `surface`
  reader | practice, `piece_id` / `exercise`, `word` (as printed) + `word_id` (matched by the six-letter
  stem rule, `db.match_word`), `at` (when it happened), `day`, `received_at`. The 88 older taps were
  copied across. Raw: counting rules are applied when read.

**API**
- `POST /v1/events {events: [...]}` → `{kept, duplicates, rejected: [{id, reason}]}`. Checked one by one
  (a bad event never blocks the batch); dated from `at` in the user's timezone; rejected when more than
  10 minutes in the future or 3 days old, or the piece / word isn't the user's.
- `GET /v1/stats` → `{day, streak: {current, best, today_counts, total_days}, active_days, today: {answers,
  words_practised, pieces_read, words_shown}}`. `active_days`: every day that counted, oldest first (the daily
  greeting's calendar, D104).
- `GET /v1/words/{id}/stats` → added, box, shown `{reader, practice}`, taps, answers per exercise,
  first/last practised, history (each answer with box before/after), changes (word_log),
  retained_on, times_relearned; and (added 2026-11-15) tap_rate (taps ÷ times shown in reading, both once
  per piece per day), lapses (days a word in box 2+ fell to 0), first_try per exercise (tries, clean),
  confused_with (top wrong fill-ins), hint_days / fill_days, median_seconds per exercise, sentences
  (verdicts in order), read_in (pieces it was shown in), last_seen, days_since_seen, days_to_retain,
  card_opens and listens (look-ups: event kinds `card` and `listen`, surface reader | practice | words;
  not "shown" and not a streak day). Added 2026-11-16: hangman (games, won, avg_wrong, hints, from
  hangman_games; hangman time comes from there too); hint_requests and seconds_to_hint per exercise from
  event kind `hint` (practice, fill | hangman | write; `events.detail` = what it showed: the fill options as JSON,
  `sentence` for hangman (`sentence+note` before 2026-12-18, when the note moved out of the hint, D102), `meaning` | `note` for write since D78), recorded when asked, answered
  or not.
- `POST /v1/practice/fill` and `/write` accept `seconds`. `POST /v1/pieces/{id}/taps` stays for older
  builds (dated on arrival).
- **D78, "Use it or explain it":** `POST /v1/practice/write` takes `{word_id, answer, hint: null | "meaning" |
  "note", seconds}` and replies `{kind: "write" | "meaning", verdict, reason, fix, meanings, points}`. Code
  (`practice.answer_kind`) decides: the answer uses the word and doesn't open a definition of it → a sentence
  (sentence judge); otherwise an explanation (meaning judge: Jev ✓ at P(right) ≥ 0.9, else Gemma). 422 for an empty
  answer, one not in Latin script, or an explanation after a hint. Saved as `practice_attempts.kind` write or
  meaning; no new table or column. The D78 prototype's `/v1/practice/meaning` and `/meaning/hint` never shipped
  to the phone and are gone.

**App:** `EventQueue` (Shared/Store): one JSON file per event in the app group's `events/` folder; sent in
batches of 200, 2 s after the last event and whenever the app comes to the front; a network failure or
401 keeps the files, any other 4xx drops the batch. Reader: an IntersectionObserver (≥ 50% for a
continuous second) posts `seen`; the piece counts as read after 10 s on screen. Practice: an exercise
appearing posts `shown` and starts the answer clock.

**Daily streak greeting (D104), built 2026-12-18:** `App/StreakGreeting.swift`. `RootView` asks
`StreakGreetingGate` each time the app comes to the front, after flushing the event queue (so a read from Safari
already counts): it fetches `/v1/stats` and shows the greeting full screen when `active_days` isn't empty and the
server's `day` differs from the one saved under `streakGreetedDay` in the app group's defaults (saved when shown).
Days are the server's `yyyy-MM-dd` strings, computed in UTC on the phone; the week starts as the phone's region has
it. The simulator greets only when launched with `-streakGreeting`, or `-streakDemo normal|one|lost|counted` (made-up
stats), so other UI tests never meet it.

**Not in this build:** stats screens (UX later), points and streak saves, account deletion with enforced
foreign keys (TD-26), duplicate practice answers on retry (TD-27).

# Points: XP (D76) — built 2026-11-21

Research: docs/points-research.md. Diagram: diagrams/infra-points.md.

**What it is:** a score that only goes up and buys nothing. It's worked out from facts already stored (D74's
principle), so there's **no XP table and no counter**. Every number lives in one table, `XP` at the top of
`src/service/points.py`; change a number there and all history is rescored on the next read. That's safe only
because XP can't be spent (see the currency below).

**How a day's XP is worked out** (`points.by_day`, per user):
- **Fill-in:** a word's tries on a day, from `practice_attempts`, judged on the **first try** and on **any hint**:
  12 clean, 7 hint, 5 wrong first try, 3 both. Nothing until the word is solved (D58: retry until right). One wrong
  try or three cost the same.
- **Use it or explain it (D78):** the word's **first answer of the day** on this card, a sentence (`kind write`) or
  an explanation (`kind meaning`), whichever came first (the one the schedule judged). Paid for what it proves:
  a sentence with no hint 15 natural / 9 could be better / 2 wrong; an explanation 10 right / 6 close / 2 wrong; a
  sentence after a hint (`hint` "meaning" or "note") 10 / 6 / 2. Later answers for the same word that day pay
  nothing. Sentences from before D78 were written with the meaning on screen: a one-time update (2026-11-25, 70
  rows) marked them `hint` "meaning", so they score as hinted sentences.
- **Hangman:** the word's first game of the day, from `hangman_games`: 6 − 1 per wrong letter − 2 for the
  hint, never below 0; a lost game is 0.
- **The cap (D101):** within one exercise on one day, words are ordered by their first try; only the first
  `FULL_WORDS` (5) pay, the rest are free practice at 0. Each exercise has its own five, so a day earns at most 165.
- **Perfect day (D101):** the day's XP reaches `PERFECT_DAY` (5 × (12 + 6 + 15) = 165): every one of the goal's
  answers at its exercise's top score.
- **Reads and the day's first activity earn nothing** (D101; they still count for the streak, D74).

Because each word scores once per exercise per day on its first try, a lost reply sent again changes nothing.
Answers don't need a phone-made id for XP (that gap, TD-27, still matters for the stats and the schedule).

**API**
- `GET /v1/points` → `{day, today, best: {day, xp} | null, week, total, perfect, perfect_days}`. `best` is the highest day,
  the earliest one on a tie; `week` runs Monday → today in the user's day (D51).
- `POST /v1/practice/fill`, `/write`, `/hangman`: each reply also carries `points` (the same object), so the
  counter updates without a second request.

**App** (`App/PracticeView.swift`): on the Practice home, Today's shuffle card shows today's XP (`TodayXP`) and
the best day as a medal (`RecordMedal`; "new best" on a record day; "A perfect day!" on one). Inside an exercise,
`ExerciseScore` sits at the end of the highlighter stroke (`HighlighterProgress`): today's XP, the medal, and "+N"
rising after each answer from the difference between two replies; a tap opens Profile. `ProfileView` (the tab
that replaced Settings) shows XP (today, best day, this week, all time), perfect days and the streak, with
Settings pushed from it. The reader shows no number.

**Not in this build:** leaderboards, friend challenges, a spendable currency, streak saves.

## Later: the currency (designed, not built)

When there's something to buy (a streak save first, D74), the currency is a **separate ledger**, never XP:

- **Table `ledger`** (append-only): `id`, `user_id`, `amount` (signed: + earned, − spent), `reason`
  (`answer` | `read` | `day` | `streak-save` | `purchase` | `correction`…), `source_key` (**unique** per user:
  an answer id, a piece id, a day, an App Store transaction id), `day`, `at`. The balance is the sum.
- **Amounts are frozen when written.** Unlike XP, a rule change applies to new rows only; a mistake is fixed
  with a `correction` row, never by editing. A recomputed balance would move with every rule change and
  could go negative after a spend.
- **Written by the server** in the same transaction as the fact that earned it (an answer, a read), keyed by
  `source_key` so a retry can't pay twice. A spend checks the balance and writes its row in one transaction,
  and the thing bought is stored as its own fact (D74: a saved day is a row the streak query reads).
- **XP keeps ranking leaderboards.** Spending never lowers XP; if currency is ever sold, a board ranked on it
  would be pay-to-win.
- **App Store (guideline 3.1.1):** currency that is **sold** must go through in-app purchase and may never
  expire. Earned currency spent on features looks allowed (Duolingo's gems), but that's inferred; confirm
  before launch. Whether to sell it is P2 (monetization).
- **Leaderboards:** scored on the server only (already true for every answer; hangman's guess log is
  re-checked). Weekly and all-time, once other users exist (D45–47 gate).

### Word lookup without saving (D92, 2026-12-06)

A similar word tapped on a card shows its own card in a popover, with "Add to my words".
- `GET /v1/lookup?word=` → `{card, saved: {id, status} | null}`: the shared card if one exists (with examples),
  else Wiktionary's meanings + rarity read on the spot. No model call, nothing written. 404 when the local
  Wiktionary doesn't have the word.
- `POST /v1/lookup {word}` → the same, after writing the shared card's examples if missing (the existing
  card-examples step; one model call, recorded in `calls`). Creates the `lexicon` row, so a later save is free.
  404 instead of the model fallback: no model-written card for a word nobody saved.
- `POST /v1/words` gains `via` (the card's word); stored in `words.via`, kept from the first save (cleared only
  when a deleted word is saved again).

### Save first, write examples later (D95, 2026-12-08)

- `POST /v1/words` no longer waits on the model for a Wiktionary word: it saves the card's meanings and replies
  (~0.2 s, was 1–2 s; 27 card calls since 2026-11-01 averaged 1.6 s, max 4.1 s), then a FastAPI `BackgroundTasks`
  job writes the examples (`dictionary.write_examples`, idempotent: only meanings still without; call recorded
  against the user). The reply's card has empty `examples` for a brand-new headword.
- The app's word card, opened before they land (its first 5 meanings with none), calls `POST /v1/lookup`, which
  writes them or returns them if the background job already did, and shows "Writing examples…" meanwhile.
- Words Wiktionary lacks still wait: the model writes their whole card in the request (`build_card` fallback).

### Spelling check (D96, 2026-12-10)

- `build_card` now returns the word to save as well: Wiktionary's own misspellings and much rarer "alternative
  forms" are saved as the main spelling (`lookup()["corrects"]`, no model).
- A word Wiktionary lacks (and no shared card has): `dictionary.near_misses` lists up to five real words within two
  edits (~30 ms), then `judge_spelling` asks Gemma (`SPELLING_SYSTEM`, purpose `spelling`) and Jev
  (`typesafe.spelling_question`, purpose `spelling-jev`; skipped with no suggestions) in parallel. A correction
  needs both on the same word, Jev ≥ `JEV_SURE` (0.7); Gemma's "real" goes on to the card writer
  (`UNKNOWN_SYSTEM`); anything else is Unverified. Jev failing means no correction.
- `words.typed TEXT` (additive): what was typed when the saved word differs; null otherwise, reset on each save.
  `POST /v1/words` and `GET /v1/words` rows carry it; the card shows "you typed “…”".
- Cost/time: ~$0.00005 and ~0.4–0.9 s per word that reaches the judges; Wiktionary words unchanged (~0.2 s).

### Word anatomy (D103, 2026-12-18)

How a word is built, on the card's headword (UX-38). Code: `src/service/anatomy.py`, prompt `prompts/anatomy.md`, app
`ios/RetAIn/Shared/UI/AnatomyHeadword.swift`. Diagram: `diagrams/flow-save-a-word.md`; eval `diagrams/eval-word-anatomy.md`.
- **Facts:** `data/etymikon/words.json` + `roots.json` (Etymikon, CC BY-SA 4.0, commit b6663ea; gitignored, provenance in
  `data/etymikon/README.md`). Read once per process (~23 MB), kept as headword → parts for the words that have them
  (English morphs, or the Latin/Greek word's parts). No parts (an origin only, nothing, or not in Etymikon): no anatomy.
- **`lexicon.anatomy TEXT`** (additive): JSON `{"parts": [{"text", "kind": prefix|root|suffix, "gloss"|null}], "literal"}`
  or `{"none": reason}`; NULL = not written yet. Reasons: `no_facts` (no model call), the model's `misleads` |
  `ending_only` | `obscure` | `unalignable`, and code's `invalid` (pieces don't join back to the word, bad JSON) and
  `no_glosses` (a split that glosses nothing). Once per headword, shared by every user.
- **Written after the save replies** (`app._write_anatomy`, a `BackgroundTasks` job next to the examples), purpose
  `anatomy`, DeepSeek v4.1 Flash with reasoning off (`anatomy.MODEL`; G.FALLBACK if it fails), ~$0.0001 and ~0.7 s.
  Input: the word, its first meaning, the facts' parts (glosses cut to 90 characters). Code keeps each gloss's first
  sense ("toward, to" → "toward"). A failed call leaves NULL for the backfill.
- **API:** every card (`dictionary.cards`) carries `anatomy`: the parts and literal line, or null (nothing to show or not
  written yet). The app draws it only when the parts spell the headword.
- **Backfill:** `cd src && python -m service.anatomy backfill` (idempotent; cards of saved, non-deleted words). Run
  2026-12-18: 271 cards, $0.014; 144 show anatomy, 86 no_facts, 10 unalignable, 9 misleads, 8 ending_only,
  7 no_glosses, 4 obscure, 3 invalid.
- **Eval:** `.venv/bin/python src/evals anatomy judge|answers|export|import|report` on `data/evals/golden/anatomy.json`.

### Dictionary search (D94, 2026-12-06)

- `GET /v1/dictionary?q=` → `{results: [{headword, pos, gloss, rarity, saved}]}`, up to 6: the typed word (or its lemma) first,
  then local-Wiktionary words starting with it ranked by wordfreq; no hyphenated compounds or word forms unless typed;
  at least 2 letters. No model, nothing written. The Words tab calls it when the query isn't one of the user's words.
- Events gain kind `preview` (surface `words`, the word's text; `word_id` only if already saved): a Words-tab look-up.

### Explore words: the discover deck (D97, 2026-12-11/12)

A swipe deck of word cards in the Words tab (**Explore words** under Add). Diagram:
`diagrams/flow-discover-words.md`. Code: `src/service/discover.py` (pool builder + serving), `src/service/embed.py`,
app `ios/RetAIn/App/ExploreView.swift`.

**The pool (built once, offline; refreshed by hand)**
- Candidates by code: single English words in both the local Wiktionary (D48) and wordfreq, word-family Zipf 2–4
  (Uncommon + Occasional, D90), carded as themselves (no names, inflections, variants: the D94 rules), no offensive or
  slang/regional main meaning. 30,450 candidates (2026-12-11).
- Labelled once by Claude Sonnet agents against `data/discover/rubric.md` + `anchors.json`: keep/drop, a reason, and
  **which meaning to show** (1-based `meaning`; the shown text is Wiktionary's, verbatim). Opus re-check on 300: 93%
  agree. 6,474 kept; `EXCLUDE` in code removes 3 more by hand (foreign vulgarities English Wiktionary can't flag).
  Output: `data/discover/labels-YYYY-MM-DD.json`.
- Origins: `data/discover/origins-YYYY-MM-DD.json`, Wiktionary etymologies (CC BY-SA) for 6,128 kept words; the card
  shows the first sentence (`short_origin`, ≤ 160 characters).
- Vectors: `data/discover/emb/baai__bge-large-en-v1.5.npy` + `.json` (word order, model), 1,024 dims per word from
  "word: meaning" via OpenRouter embeddings. Gitignored (~26 MB); rebuild with the command below.
- **Refresh** (when the Wiktionary dump is refreshed; the labelling step costs agent time, so the founder decides):
  1. `.venv/bin/python -m src.service.discover build <candidates.json>`: candidates + a counts report.
  2. Label them (agents, same rubric) into a new `labels-<date>.json`.
  3. `.venv/bin/python -m src.service.discover origins <labels.json> data/discover/origins-<date>.json`
  4. `.venv/bin/python src/evals recommend embed baai/bge-large-en-v1.5` (cents; overwrites the vectors file).
  5. Restart the service. Startup loads the newest `labels-*.json` into `discover_pool` (idempotent upsert, nothing
     deleted; serving reads only the newest `built`). Config: `RETAIN_DISCOVER_POOL`, `RETAIN_DISCOVER_ORIGINS`,
     `RETAIN_DISCOVER_VECTORS` override the paths.

**Tables** (additive)
- `discover_pool(word PK, zipf, meaning, gloss, built)`: the kept words of each labelling.
- `discover_seen(user_id, word, verdict retained|skipped|known, source community|taste|horizon, at, day, skips;
  PK user_id+word)`: one row per word a reader swiped, holding the latest verdict and how often it was skipped.
- `word_vectors(model, text, vec BLOB; PK model+text)`: vectors of readers' words outside the pool ("word: first
  meaning"), shared by all readers, no user data; fetched when first needed (≤ 50 per request; OpenRouter bills ~$0.0000001 a word). Each fetch is a `calls` row
  (purpose `discover-embed`, billed cost and host from OpenRouter's reply), so it counts in the reader's spend.

**Endpoints**
- `GET /v1/discover/next?limit=&exclude=` → `{cards, words}`. `exclude`: comma-separated words the phone already
  holds (≤ 40), so a refill deals new ones. Each card: word, gloss, `sense` (0-based meaning to show), zipf, band,
  source, `readers` (community) or `because` (taste), the shared word card as a lookup shows it, origin. No model
  call except embedding new reader words.
- `POST /v1/discover/{word} {verdict, source, via}` → `{word, verdict, saved}`. 404 when the word isn't in the pool.
  `retained` goes through the normal save (`add_word`, D95: examples written after; `via` = a taste card's because).

**Order** (`next_cards`)
1. **Community:** pool words saved by ≥ 5 other readers (`K`), shown "Saved by N readers" (counts only).
2. Then the `MIX` pattern, 1:1 for now: **taste** (each pool word scored by the mean of its 3 highest cosine
   similarities to the reader's words, z-scored, + 0.5 × closeness to their level; one card per word of theirs, none
   within cosine 0.75 of a dealt card) and **horizon** (a seeded shuffle of the 200 words nearest the reader's
   level). When one runs out the other fills; no vectors (file missing, embedding down) means horizon only.
3. **Level:** median Zipf of the reader's carded words, moved 0.1 rarer per "I know it" in their last 20 verdicts,
   kept within 2–3.99.

**Verdicts:** right swipe / Retain it saves the word; left swipe / Skip for now hides it for 30 days
(`SKIP_BACK_DAYS`), then it can be dealt again through the normal order, and a second skip is final
(`SKIP_RETIRE`); I know it is final and moves the level. No XP. Words the reader already has (any status) never
appear.

**Measuring:** `.venv/bin/python -m src.service.discover mix <user_id>` (retain rate per source: the taste vs
horizon trial). The order's offline eval: `.venv/bin/python src/evals recommend run <user_id> [models]`
(hidden-words test; 2026-12-11, n = 219: taste+rarity with BGE put 31.5% of hidden words in the top 500, rarity
alone 14.2%; report in `data/evals/recommend-2026-12-11.json`).

**App:** `ExploreView` keeps a queue, refills at < 3 cards (6 at a time, sending its queue as `exclude`), and asks
`POST /v1/lookup` to write examples for the top two cards that lack one. Long cards scroll inside the card; a drag's
direction is locked at its start (sideways swipes, vertical scrolls). Debug builds only: `-exploreDemo` deals two
fixed cards (`ExploreDemoCards.swift`) with no server calls, for the worst-case UI test.

**Not in this build:** a first-run gate (UX-3), undo, skips as a negative taste signal, a Wiktionary credit line
(needed before anyone else installs).
