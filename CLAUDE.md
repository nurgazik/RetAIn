# RetAIn

iOS app concept (pre-code): helps advanced ESL speakers retain new vocabulary. The user
captures words they want to keep; whenever they are reading something — anywhere — they
run it through RetAIn on demand and read it back with their words placed where they fit
idiomatically, with tap-to-reveal highlights as the retrieval signal. Repetition inside
reading the user already chose.

Founder/PM: Nurgazy Budaichiev (also the PoC test subject).

## Current phase

**MVP build (Phase 2) after PoC 2 passed its technical gates (D35–D38, 2026-09-24).**
PoC 1 (a daily digest) is closed: habit never formed and a readable digest is a content
business the founder declines to run. PoC 2's gates (Safari/share-sheet feasibility,
engine word-fit, link legality, competitive scan) are answered in docs/poc2-transform.md.
Built so far: **M1** transform service (`src/service/`, FastAPI + SQLite, launchd agent
`com.retain.service` on the Mac mini, port 8585) and **M2** iOS app shell (`ios/RetAIn/`,
xcodegen project: app + share extension + Safari action). Engine: Gemini Flash-Lite
rewrite with idiomatic QC + fact judge (D36). Next: device validation, monetization (P2),
TestFlight (M9). The digest pipeline is retired but kept in the repo; the G1 spike lives
in `spikes/`.

## Key documents

- `docs/backlog.md` — **the living work list**: four epics (Tech Debt, Monetization, UX,
  Administration), the founder's pending decisions (DEC-n), done ledger. Update item
  status here as work lands; ids are stable.
  New items go in through the global `add-to-backlog` skill (see Backlog below).
- `docs/poc2-transform.md` — **PoC 2 record**: rationale, hypothesis v2, iOS entry-point
  feasibility, gates, spike findings, engine measurements. Extend it; don't fork it.
- `PROGRESS.md` — **read this first when starting a session**: current state, next-up
  queue, and the dated narrative log. Update its NOW block and append an entry at the
  end of every working session — the founder relies on it to catch up after days away.

- `PRD.md` — product source of truth: hypothesis, decisions log (D1–D104), risks, and the
  horizons (PoC 1 closed / PoC 2 / MVP / Future state). Update the decisions log when a new product
  decision is made; park good-but-deferred ideas in Horizon 3, never drop them.
- `docs/content-sources.md` — verified licensing research on rewritable content sources
  (what's usable, what's ruled out, per-source prompt wrappers). Don't re-research; extend it.
- `data/words.json` — the target word list (the founder edits this by hand; the pipeline
  reads it and later appends serving stats). Don't regenerate or reorder it.
- `docs/architecture.md` — digest-era pipeline skeleton (retired half) **plus the M1
  transform service design (D38)** at the bottom: API contract, tables, auth, hosting.
- `ios/RetAIn/project.yml` — the iOS app; regenerate with `xcodegen generate`; never edit
  the .xcodeproj by hand. Run tests with the dev token: see PROGRESS.md M2 entry.
- `docs/model-bakeoff.md` — rewrite-model evaluation record (6 models, 7 configs, the
  deliberation/word-discipline dose-response finding). Extend it when testing new models;
  harness is `src/bakeoff.py` (`python3 src/bakeoff.py <model-filter>`).
- `docs/unit-economics.md` — every model call by trigger, what's kept on the shared word vs
  thrown away, and cost per piece / per user-day from the `calls` ledger. Input to P2; extend
  it when a model step is added or changed.
- `diagrams/` — Mermaid diagrams of major architecture and product/UX moments, one file
  each, indexed in `diagrams/README.md`. Add one when a decision changes a flow; keep them current.
- `src/evals/` — **standing model evals** (cheap × fast × quality) on the frozen golden set in
  `data/evals/golden/` (private reads gitignored); registry `data/evals/models.json`; results
  `data/evals.db`. `.venv/bin/python src/evals report`. Use this, not new one-off scripts.
  `src/evals recommend` is the discover deck's order test (hidden words; D97).
- `data/etymikon/` — word-anatomy facts (D103; Etymikon, CC BY-SA 4.0): JSON gitignored, provenance and how to re-fetch
  in its README. `src/service/anatomy.py` reads it.
- `data/discover/` — the Explore words deck's pool (D97): `labels-*.json` (words labelled once, with the meaning to
  show), `origins-*.json`, `rubric.md`; vectors in `emb/` (gitignored). Rebuild steps: `docs/architecture.md`.

## Backlog (for the add-to-backlog skill)

- **File:** `docs/backlog.md`. One table per epic: `| # | Item | Value | Trade-off | Implementation |`.
- **Epics and prefixes:** Tech Debt (TD), Monetization (MO), UX (UX), Administration (AD).
  Pending founder decisions are DEC-n in the table at the top; its **Blocks** column lists
  the items waiting on each.
- **Personas:** *a reader* (an advanced ESL speaker using the app); *the founder/operator*
  (runs the service, the business, the App Store). The founder is also the only user today.
- **Check for duplicates and dependencies in:** PRD.md decisions log (D-n; stories must
  respect them) and §9 Horizon 3 (parked ideas: "someday" items go there), the backlog's
  done ledger, and the NOW block of PROGRESS.md.

## Closeout (for the closeout skill)

The founder runs `/closeout` by hand when a feature is done. What to check, and what triggers each:

- **Docs:**
  - `PRD.md` decisions log: a product decision made or changed → a new D-n, or a dated amendment
    on the existing one (never rewrite the original text).
  - `docs/backlog.md`: items started or finished → a dated progress note in the row; finished → the
    done ledger; a DEC-n answered → its row and the items it blocked.
  - `PROGRESS.md`: every closeout → the NOW block (state, next) and a dated entry at the top of the log.
  - `docs/architecture.md`: a new or changed table, endpoint, config setting, data file or rebuild
    procedure → its section (the current state, not the history).
  - `diagrams/`: a flow changed → its diagram and its row (status column) in `diagrams/README.md`.
  - Evals: a model step added or changed → its eval in `src/evals/` and results in `data/evals/` (D55);
    rewrite-model changes → `docs/model-bakeoff.md` and `data/evals/models.json`.
  - `docs/poc2-transform.md`, `docs/content-sources.md`: only when the engine or content sources change.
  - `CLAUDE.md`: Current phase and Key documents, when the project's shape changes.
- **Verify:** `.venv/bin/python -m pytest tests -q`; after `src/` or `prompts/` changes, restart the
  service (`launchctl kickstart -k gui/$(id -u)/com.retain.service`) and `curl -s localhost:8585/healthz`;
  app changes: `xcodegen generate` if files were added, then the feature's UI tests in `ios/RetAIn/`
  (dev token from `.env.local` as `TEST_RUNNER_RETAIN_DEV_TOKEN`).
- **Outside the repo (offer, never do unasked):** `git push`; the founder's evals & orchestration Google
  Sheet (a model step's eval, model, cut-off, score, cost); Figma screens.

## Phone-driven loop (the default way of working, from 2026-12-12)

The founder steers from the Claude iOS app (Code tab, Remote Control); the Mac mini builds and
delivers; he judges on his iPhone. Optimise for this; sitting at the Mac is the exception.

1. **Spec first.** He describes one feature. Restate it as a short spec and wait for his yes
   (sessions start in Plan mode: his global `defaultMode`). Product decisions are still discussed
   before code, as everywhere in this file.
2. **Branch** `feat/<slug>` off `main`, implement. After `src/`/`prompts/` changes restart the
   service (the phone's build talks to this checkout's live service, branch code included).
3. **Check it yourself** in the simulator with the `ios-loop` skill (`.claude/skills/ios-loop/`):
   build, screenshot, AXe; fix until it matches the spec. Run the feature's UI tests.
4. **Deliver** with `.claude/skills/ios-loop/deliver.sh`: phone on the Mac's Wi-Fi → direct
   install; otherwise a tailnet-only install link (he opens it in Safari, taps Install).
5. **Reply in 2–3 lines** (what changed, what to look at on the phone, what's unfinished), then
   his numbered next step. Commit locally; merge to `main` on his word; push only at milestones.

Machinery: launchd agents `com.retain.remote-control` (`claude remote-control` in this repo,
log `~/Library/Logs/retain-remote-control.log`) and `com.retain.builds` (install-link server,
127.0.0.1:8586 → Tailscale Serve :8443, tailnet only). Restart either with
`launchctl kickstart -k gui/$(id -u)/<label>`. TestFlight is deferred to AD-6.

## Working conventions

- **Fundamentals demand research + joint decisions.** For anything foundational
  (content sources, digest model, core UX, model choice), the founder wants meticulous
  investigation with tangible evidence of existing patterns — never a quick unilateral
  call by the assistant. (Lesson learned: prematurely accepting a single news source;
  a founder-pushed research sweep proved 6 sources existed.) Quick pragmatic calls are
  fine for implementation details. Log agreed decisions in the PRD decisions log.
- Product decisions get discussed before implementation; the founder thinks in
  PoC → MVP → Future-state horizons — scope suggestions accordingly.
- Rewrite quality bar: words only where genuinely idiomatic (awkward collocations teach
  wrong usage — worse than nothing); advanced reading level, never simplified.
- Cost posture: engine model is Gemma 4 26B via OpenRouter, zero-retention hosts,
  ~$0.001/piece, self-checking; fallback gemini-3.1-flash-lite (PRD D42, docs/model-bakeoff.md).
  **Every model step has an eval (D55): no model step ships without a matching eval set.**
  Model changes go through `src/evals` first. Any yes/no, choice or score step is also tested against
  TypeSafe's Jev (D54; flow in diagrams/README.md (evals section)). QC gate is ON (D19);
  check its revisit triggers before MVP work or model changes.
- Scope guards: shared links are read **on the phone** by one reader per source
  (`ios/RetAIn/Shared/Sharing/`): Reddit (D45), Facebook public posts (D46), X via oEmbed
  (D47), any web page; the server never fetches links. D45–D47 hold only while the founder is
  the only user — revisit the terms before anyone else installs the app. Engine mode is rewrite with relaxed fidelity
  and the fact judge (D36); monetization undecided (P2) — decide before anyone but the
  founder uses the product; no Anthropic model runs unless the founder asks (cost).
- Service secrets live in `.env.local` (`RETAIN_SESSION_SECRET`, `RETAIN_DEV_TOKEN`,
  `RETAIN_APPLE_BUNDLE_ID`); the dev token is for curl/simulator only.
