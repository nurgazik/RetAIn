# RetAIn — Progress Log

Catch-up file for founder and assistant alike. **Convention: update the "Now / Next"
block and append a dated entry at the end of every working session.** Newest entries
first. Decisions live in PRD.md's log (D1–D103); this file is the narrative timeline.

---

## NOW (as of 2026-12-18)

**Phase: MVP build (Phase 2) — M1–M6 built and verified on the founder's phone; Sign in
with Apple live; membership active; M8 (monetization) and M9 (TestFlight) remain.**
PoC 1 (daily digest) closed 2026-09-24; PoC 2 passed its technical gates (D35). Product
shape: capture words → share/copy whatever you're reading → sheet over the host app →
piece with your words → My Reads. Service: `src/service/` on the Mac mini, public HTTPS
via Tailscale Funnel. App: `ios/RetAIn/` (xcodegen).

**2026-09-30 (D53): in-app exercises join the transform.** The transform alone doesn't give
retention: in 34 pieces with the full ~235-word menu, 77% of words were never placed. Next: daily
exercises — fill in the word (code-checked) and write your own sentence (a model judges natural
usage). Code schedules the words; the list stays unlimited; the user marks retained. Competitive
scan done (docs/poc2-transform.md §10): AI-graded sentences already ship elsewhere (VORCA,
ReadUnbound), so the combination with the transform is the differentiator.
**Next up: TD-20 (sentence-judge eval) → UX-16 (exercise screens).** Founder to-do: try ReadUnbound.
**2026-12-18 (D104): a daily streak greeting.** The first open of each day (after 4 am) shows the flame with your streak, one line on what today needs ("Practise to make it 13." / "Start a new streak today."), and the month: streak days yellow on a band with a coral flame on each, missed days grey, today dashed; arrows back through earlier months; **Let's go** → Practice. Skipped until something has ever counted. `/v1/stats` adds `active_days`. Merged and pushed; first real morning check on the phone 12-19.
**2026-12-18 (D103): word anatomy on the word card.** The big word shows how it's built: a coloured bar under each part, a short gloss under it, *literally "…"* below (equ·anim·ity, "even mind"). Facts from Etymikon (CC BY-SA); DeepSeek v4.1 Flash lines them up and glosses them, once per word after a save, or says none; chosen on a 65-word eval of 5 models (46 good, 2 misleading; Gemma 20 and 5). 144 of 271 cards show it; the rest stay plain (86 have no parts in Etymikon, e.g. foist). On the phone, founder: "works well"; merged, not pushed. **Open:** ~3 in 65 still mislead (supplant); the Etymikon credit (AD-9). A Wiktionary fallback for the 86 plain words: declined by the founder (12-18).
**2026-12-17 → 18 (D102): clue cards and a wrong try you can learn from.** Fill in the word: MEANING and YOUR NOTE as labelled rows under a hairline in the sentence card. Hangman: the same clue card under the tiles, **your note from the start** (it was part of the hint); the hint adds only the sentence (still −2 XP). A wrong fill-in try: the word on a light red highlighter, a **Not quite** card with the wrong word's meaning, **Try again** instead of Next; Check kept above the keyboard. All three picked as "B" from Figma sketches (retain-031, -032, -033). On the phone, merged and pushed. **Open:** the founder hasn't yet seen Check above the keyboard or Hangman's note row (the simulator's words have no notes and it wouldn't show its keyboard).
**2026-12-14 → 15 (D101): the day is 5 of each; XP only inside it; perfect days.** Practice home: Today's shuffle card (XP, best-day medal), tiles with a highlighter stroke out of their 5 and a tick once it's in (D101 amended 12-15); inside an exercise the XP chip became today's XP and the medal at the end of the stroke (D98 amended); a single exercise is titled with its name. Hangman polish from the founder's Figma notes (You got it!, dusty blanks in the hint, errors as a box with Try again, done-for-today checkpoint). **How design works now:** the founder's local Figma bridge (`~/Developer/figma-bridge`, scripts `retain-0NN-*.js`, no Figma MCP cap); he pulls a script, picks a variant, the assistant builds it.
**2026-12-13 (D100, slice 2): the v2 look on every other screen.** Words, word card, My Reads, Profile, sign-in, the share sheet's wait, Explore's last card, and Practice's inner screens (exercise headers, verdicts, Round done, the end screen as sketched) now use New York, flat cards, plain-text secondary actions and drawings; 8 new drawings in the same grammar (stand-ins, like slice 1's). Visual only. Still open in D100: tab bar in practice, feedback as a sheet, rarity card, dark mode (drawings have no dark versions), where final drawings come from. Branch `feat/look-v2`.
**2026-12-12 (D100): look and feel v2, calm and illustration-led (reference: Balance).** Research and direction in docs/visual-design-research.md; a four-screen sketch (Practice, a right answer, Done for today, word card) approved: "Direction holds". New York + SF Pro, flat white cards, one ink-blue button, concept illustrations in one grammar (ink line, highlighter fill, pastel circle; no people). **Figma:** section "v2 direction · calm & illustrated" (below Claude's drafts) has the foundations (22 colours, 20 text styles, 3 shadows) and 8 illustration components; **the UI components and 4 screens are not built**: the Starter plan's 20 Figma MCP calls a month ran out mid-build (founder to choose: wait for the reset, upgrade, or run the build as a local Figma plugin). The failed components script was likely rolled back (an earlier failure was), not verified. Sketch: tailnet page /design-sketch-20261212/. Nothing in the app yet.
**2026-12-12 (D98 layout): the Practice tab is one goal with two ways to reach it.** TODAY heading (goal + bar), then **Mixed practice** (the session), then **Or pick one** (three rows, each with its count today). On the phone; founder: "good for now". Pushed.
**2026-12-12 (D98): practise one exercise again, under Today's practice.** Practice shows Today's practice first, then three cards (Fill in the word · Hangman · Use it or explain it) that start one exercise alone, in rounds of 5 with a checkpoint; every answer counts toward the same 15 (D85). Layout A from the Figma drafts. Simulator: a hangman game from its card moved Today's practice from Start to 1 of 15. **Next:** try it on the phone (fresh install from Xcode). Caveat logged in D98: per minute, fill-in earns about as much XP as use it. **D99 (same day):** the session now serves the exercise least done today (ties fill-in → hangman → use it), so after single exercises it catches up the skipped types; alone it cycles as before.
**2026-12-12 (D97): Explore words, a swipe deck in the Words tab: built, on your phone, closed out.** Words → **Explore words** deals one word card at a time (Wiktionary meaning, AI-written example, similar words, origin on trial). Swipe right / **Retain it** saves; left / **Skip for now** hides it 30 days (a second skip is final); **I know it** (full width) is final and moves the deck rarer. Order: community words (≥ 5 readers), then **taste** cards (like your words, BGE vectors, "Because you retain X", no near-twins) alternating 1:1 with **horizon** cards (any theme, at your level). Pool: 6,471 words labelled once by Claude agents. No first-run gate, no daily cap, no XP. **Next:** swipe ~100 cards over a few days, then `python -m src.service.discover mix <your user id>` compares retain rates and we set the ratio. **Open:** onboarding (UX-3), hoarding (UX-35), a Wiktionary credit before anyone else installs (AD-9).
**2026-12-10 (D96, live): misspellings get corrected, unknown words stay Unverified.** A typo is saved as the real word when Gemma and Jev (≥ 0.7 sure) pick the same one from the dictionary's near misses; the card says "you typed “…”". Wiktionary's own misspellings are corrected by code. Eval: 134 words, 1 wrong correction (Gemma alone: 8). Your *unincumbered* is now *unencumbered*. Server restarted; UI test adds *camaraderi* → *camaraderie*. **Needs a fresh install from Xcode** for the "you typed" line. *jumbatron* (your row and its shared AI card) and your test word *witchcraft* deleted (founder, 2026-12-10; backup in `data/backups/`). Pushed.
**2026-12-08 (D95): save first, write examples later.** Adding a word replies in ~0.2 s (was 1.5–2 s: the model writing examples); the examples follow within ~1–2 s, and a card opened sooner fetches them ("Writing examples…"). Server restarted; UI test adds *lugubrious* and opens its card.
**2026-12-06 (D94): look before you retain (Words tab).** Search shows your words, then "From the dictionary" (common words first, first meaning + rarity); a tap opens a preview (meanings, rarity, an example, **Retain it**). Share sheet, Siri and the **Add** field save at once (2026-12-07: Add went back to saving directly; founder: typing a word and tapping Add is the decision). On save the Add button turns green with a ✓ that pops in, plays the success haptic, and goes back to "Add" after 1.2 s (2026-12-08).
**2026-12-06 (D93): "Retain it" everywhere a word is saved.** Retain it → **retaining** (was "learning" on screen) → retained; "Mark as retained", "Retain again". Labels like *countable* now follow the definition.
**2026-12-06 (D92): a calmer word card; similar words you can tap and add.** Meanings grouped under *adjective* / *verb*; one example each (word highlighted) with "N more examples ⌄"; "Seen in N reads" gone. Similar words are light pills: tap one for its meaning, rarity, an example (written on first tap, ~2–5 s, then kept) and **Add to my words**; words added that way remember the card they came from. Server restarted; checked in the simulator.
**2026-12-06 (D91): rarity is a reading-distance icon.** One icon beside the pronunciation (book · stack · shelf · bookcase), no dots, no rarity line; tap it for a popover listing all four bands with this word's marked. Words list shows the icon too. Verified in the simulator (UI test opens and closes the popover; screenshots at three text sizes). **Needs a fresh install from Xcode.** Figma screens still show dots (founder to update).
**2026-12-06 (D90): four rarity bands, one word each.** Common ●●●● · Occasional ●●●○ (was "Advanced") · Uncommon ●●○○ · Rare ●○○○ (Rare and Very rare merged: less than once every 100 books). Server restarted and serving the new bands; app + tests updated. **Needs a fresh install from Xcode** (until then the old app shows "occasional" words as "Very rare"). Figma to follow (founder). **Figma drafts (same day):** word card with synonym pills + "with your note" screen (Light screens); Daily streak welcome screen, streak calendar and flame components in "Claude's drafts". Open: what the flame shows on a 1-day streak.
**2026-12-06 (D89): synonyms on the word card.** Up to 3 pills under each meaning, most common first; only the synonyms Wiktionary's editors wrote (the Thesaurus-page clusters, 74% of links, are skipped as noise). No model, no cost. 179 of your 274 cards (278 of 961 meanings) have some; filled on the server already. Reference file rebuilt from a fresh dump (kaikki 2026-10-30, kept in `data/dictionary/`). Server live; **not yet checked by the founder** (simulator or phone). Pre-existing failing test, unrelated: ReaderPopupTests.testHeaderShowsDekAndSourceLine (date off by a day).
**2026-12-06: Figma set up for the founder's screen design.** File "Incubator Projects - Personal", page RetAIn: colour variables (two one-mode collections, RetAIn Light / RetAIn Dark: the Starter plan allows one mode per collection), 12 text styles, 9 components on each light/dark board, a foundations section (colour + type), and 13 light screens built from fresh simulator screenshots (Practice flow, Words, word card, My Reads, reader, Profile, Settings). Founder iterating now. Dark screens wait for the holistic redesign (founder 2026-12-06). Open: Starter vs upgrade; two dark-mode contrast bugs found (right fill-in word 1.3:1, highlighter chip 2.7:1), no backlog item: founder will fix them in the holistic UI refresh.
**2026-12-06: direction change: the founder designs screens in Figma; the assistant advises on UI.** Slice 1 (D88) stays (founder: "not bad for now"); slice 2 (end screen + streak tick) and later slices paused. The streak's place on the end screen was proposed, not decided. Figma MCP connected (account Nurgazy, Starter plan).
**2026-12-05 (D88): motion system + in-session feedback built (slice 1).** Three springs and a haptic map in `Brand.swift`; right answers get a highlighter sweep + success haptic, wrong fill-in tries a red-pencil strike (no more shakes), sentence verdicts get haptics, cards slide like pages, XP rises and rolls, hints unfold. **Not yet checked by the founder on the phone** (feel can only be judged there). Next slices: end screen + streak; retained / share-sheet / Sounds toggle; audit the rest.
**2026-12-05 (D87): look and feel direction + micro-interactions research.** Minimal UI, crafted micro-interactions, no mascot or characters, XP and streak only, sound off by default. Research and a proposed motion system (tokens, haptic map, moments map, build order; iOS 17 built-ins, no new dependency): docs/micro-interactions-research.md. **Nothing decided beyond D87: founder to react to §6.**
**2026-12-05 (D85): Today's practice built (UX-33).** Practice opens on a "Today's practice" card: 15 exercises (or everything available if fewer), ~7 min, cycling fill-in → hangman → use it; an end screen (exercises, words, XP, words back tomorrow) with Keep going (one more cycle of 3, then a light "+3" checkpoint) or Finish; "That's everything for today" when nothing is left. **D86 (same day): Practice is just that card** — the single-exercise tiles and "Words so far today" removed (Mark retained stays on the word card and in Words). App only, no server change; streak unchanged. Research: docs/daily-session-research.md. **Not yet checked by the founder** (simulator or phone).
**2026-12-05: exercise types research (UX-32).** What RetAIn doesn't test yet, with evidence: docs/exercise-types-research.md. Strongest gaps: collocation practice (no consumer app has it), "which meaning?" inside the reader, one paragraph with several words, a word's other meanings. Your own 62 sentences: 16 of 23 problems with the word were how it's used, not what it means. **Nothing decided: founder to answer §6.**
**2026-12-05 (D83, D84): Jev checks fixes; Hangman wraps long words.** A "Try:" fix Jev scores below 0.5 is hidden (verdict and reason stay; 26% hidden on a fresh eval run); Jev down → fix shown. Words over 12 letters wrap onto rows of ≤12 (UX-30, hangman part). Service restarted; **not yet checked by the founder.**
**2026-12-05 (D82): sentence judge chosen (TD-20 closed).** Gemma 4 26B stays (0 missed misuses, cheapest viable of 8 models); a fix that drops your word now gets one retry, else no fix (fixes keeping the word 67% → 100%). Service restarted. **Not yet checked by the founder.** Jev gate on every fix tested, not built: at a 0.5 cut-off it hides 12 of 13 bad fixes and 1 of 40 good (n = 62).
**2026-11-30 (D81): long word cards show 5 meanings, then "Show all N meanings"** (UX-31 built); the buttons sit under meaning 5. None of the founder's 35 words has more than 5 meanings yet. **Checked by the founder in the simulator 2026-11-30.**
**2026-11-30: worst-case layout pass (UX-30, UX-31).** Tried Emil Kowalski's `break-ui` skill (read only, not installed: the install into `.claude/skills/` was blocked). A screenshot test renders the word card, hangman and the fill-in gap with worst-case data; found a 19-letter hangman word and AX3 text push screens past the edge, and the "from …" header hyphenates the word. Logged, nothing fixed. **Founder to decide (UX-31):** collapse a long card to 5 meanings, or move its buttons up. Practice's "due" wording removed (D66): the chooser reads "N of M words practised today"; **Checked by the founder in the simulator 2026-11-30.** Two UI tests still looked for D78's old "Use it in a sentence" labels; fixed.
**2026-11-30 (D80): GIFs on the word card, test period only.** GIPHY's top 3 for the word at the end of every card (Words, Practice, reader), "Powered By GIPHY". Built despite the spike (49% helped, 14% misled, n = 35): the founder judges in context; keep or remove before anyone else installs. **Checked by the founder in the simulator 2026-11-30.** (the key comes from the gitignored `ios/RetAIn/Secrets.xcconfig`, already on this Mac).
**2026-11-30 (D79): each exercise gets its own words.** Starting an exercise claims its own round of 5, words no exercise has had today first, so exercises 2 and 3 no longer replay exercise 1's words; a won hangman now moves a word up like the others (less XP). Server live; **Checked by the founder in the simulator 2026-11-30.**
**2026-11-25 (D78): "Use it or explain it" replaces "Use it in a sentence".** The card shows only the word: write a sentence with it (15 XP) or explain what it means (10 XP); Show meaning, then Show my note; after a hint only a sentence counts (10 XP). First on the chooser. Your past sentences now score 10 instead of 12 (the meaning was on screen). **Checked by the founder in the simulator 2026-11-30.** Founder to-do: blind-label the 117 eval answers (`.venv/bin/python src/evals meanings page`).
**2026-11-22: XP documented, ready for the phone.** How XP is worked out and the future currency ledger: docs/architecture.md ("Points: XP"), diagrams/infra-points.md; next steps parked in PRD Horizon 3. "Couldn't load practice" on the phone was a stale Tailscale tunnel, not the build: switch Tailscale off and on in its app.
**2026-11-21 (D76): XP built.** A counter on Practice (today · best day, +N after each answer, tap → Profile); **Profile replaces the Settings tab** (XP, streak, Settings inside). Worked out on read from answers, games and reads; your history counts (best day 170, all-time 1,283). **Checked by the founder in the simulator 2026-11-30.**
**2026-11-17: points: research done, nothing decided.** docs/points-research.md (UX-27): no product pays for opening the app; evidence favours paying for attempts and progress over perfection, half for practice the schedule didn't ask for, and a score kept separate from a spendable currency. Draft design + open questions for the founder in §5–6. No code.
**2026-11-17 (D75 amended): See it in action is a button on the word card** (Words, Practice, Reader), above **Mark retained | Delete** (renamed from "Got it — mark retained"; now 50/50). It opens PlayPhrase.me's search for the word in the in-app browser (their film/TV clips; we host nothing; no API exists). The 11-16 Practice card + reel of words is gone. Entertainment: no schedule, streak or "shown"; logged as a `watch` event. **Needs a fresh install from Xcode.** A reel of the clips themselves is parked (PRD H3).
**2026-11-16: word stats on the card + practice polish.** Every word stat is listed at the end of the word card (for the founder to review before stats screens are designed), now incl. hangman games and hint requests (new `hint` event: when asked and what it showed). Practice: the user's note shows with hangman's Hint and under fill-in's meaning (word blanked until solved); hangman's button says "Hint"; the sentence field + Check stay above the keyboard; Polished/Try mark what changed (added highlighted, removed struck through). **Needs a fresh install from Xcode.** Fill-in's note sits inside the sentence card (founder 11-16), so the keyboard doesn't cover it; "shown in practice" is not backfilled (founder: no).
**2026-11-15 (D74): streaks and stats — data built, no screens yet.** Daily streak = a day with a practice
answer or a read; no protection until points exist; "shown" only in the reader (≥ half the word for 1 s) and practice.
Server records facts (review log, word_log, one events table from the phone) and works out `/v1/stats` and
`/v1/words/{id}/stats` on request. **Needs a fresh install from Xcode**, then the founder checks the numbers. Stats UI next.
**2026-11-11 (D73): fill-in sentences rotate through 24 settings** — a word's new sentences are each written in one of
three settings offered (work, history, sport, food…), so they stop being near-copies. Server only; live now. **OpenRouter
key replaced by the founder 11-11:** Gemma is the primary again (it had been on the Flash-Lite fallback since 10-26); TD-25 = an alert.
**2026-11-02 (D72): each exercise shuffles its round** — fill-in, sentence and hangman visit the round's words in their
own order (fixed for the day), so one exercise doesn't reveal the next. Needs a fresh install from Xcode.
**2026-11-01 (D71): Words show/sort menu + Learn again** — one filter icon: Show (All · Learning · Retained) and Sort by
(A–Z · Newest · Oldest), remembered; a retained word's card has Learn again (starts over). Needs a fresh install from Xcode.
**2026-11-01 (D70): the notebook look on every screen** — cream paper, chunky ink cards and buttons, ink blue + highlighter,
rounded type, handwritten titles, lined handwritten note cards; light and dark; native lists kept. Needs a fresh install from Xcode.
**2026-11-01 (D69): hangman** — third exercise: guess the word from its meaning, 6 lives, sentence hint, stardust tiles;
every game stored for stats (`hangman_games`). Needs a fresh install from Xcode.
**2026-11-01: Words tab A–Z** — learning and retained each sorted alphabetically. Needs a fresh install from Xcode.
**2026-11-01 (D68): meaning decides, grammar is polish** — "✓ Meaning correct" + "Polished: …" when the word is used
right; grammar never counts. Judge polishes first, then judges. Stress test (100 sentences): grammar-only 35/35 pass
(was 17/35), no misuse let through. App result card changed: needs a fresh install from Xcode.
**2026-11-01 (D67): sentence judge v2** — right if ANY card meaning fits; only the target word is judged (slips elsewhere
ignored); the reason is always shown. Eval: false alarms 9% → 4%, fixes keeping the word 43% → 84%. **Blocker found:
OpenRouter key rejected (401) since ~Oct 27 — every model call runs on the Flash-Lite fallback.** Founder: leave for now.
**2026-10-31 (D66): practice is one list, no limit** — every learning word, due ones first, as far as you like;
no today's set, no locked review ahead. Words without a fill-in sentence are retried and named. **Open:** why Jev rejected
every sentence for *untarnishable* and *uncouth* (check before touching the threshold; D55). Needs a fresh install from Xcode.
**2026-10-30 (D65): stardust fill-in gap** — the blank is now the input: one shimmering dust cluster per letter inside
the sentence, letters appear as you type, judged only on Check (wrong → the gap shakes, red word). Fixes the gap
vanishing at a line end. 10-31: teal tiles + caret; the solved word is bold teal and opens its card. Hangman parked as its own future exercise (UX-22). Needs a fresh install from Xcode.
**2026-10-30 (D64): RetAInize tab removed** — reading starts from the other app's share sheet or the Safari action;
the app opens on Practice. Needs a fresh install from Xcode.
**2026-10-30 (D63): search my words** — search bar on Words: word, meanings and notes; forms and misspellings found;
"Add" from search. Needs a fresh install from Xcode.
**2026-10-29 (D62): Delete replaces Archive** — swipe or card button; the word disappears for the user (soft delete
on the server); saving it again starts fresh. The founder's 5 archived words are now deleted.
**2026-10-29 (D61): how common a word is** — every card shows five dots + "Uncommon · about once every 10–100 books"
(wordfreq, word family, no model); dots on the word list. Needs a fresh install from Xcode.
**2026-10-28 (D60): practice without a cap** — today's set (due + new) then review ahead, rounds of 5 with a checkpoint;
fill-ins always model-written from a shared bank, never the same sentence twice; review ahead never promotes a word.
Needs a fresh install from Xcode. **Next: gamification** (later, separate track: research first).
**2026-10-26 (D59): a personal note on each saved word** — add/edit on the word card (list, capture screen, reader sheet),
shown in practice, never sent to a model. Needs a fresh install from Xcode to see it on the phone.
**2026-10-05 (D57): Practice opens on a chooser** (fill-in or sentences, any order, either alone); the schedule moves a word
on either exercise. Needs a fresh install from Xcode to see it on the phone.
**2026-10-04 (D56, UX-16): daily practice BUILT** — new **Practice** tab: 5 words/day, fill-in (from your reads or
Gemma+Jev, meaning shown as the cue) then write-a-sentence (Jev ✓ at ≥ 0.9, else Gemma verdict + reason + fix), summary
with Mark retained, Leitner 1/3/7/14/30, 7 pm reminder. Simulator walk-through passes; **not yet on the founder's phone —
install from Xcode and react on the UI.** Rule D55: every model step has an eval (feedback + fill-in evals built today).
**2026-10-04 (D54, TD-21): Jev PoC planned** — test TypeSafe's Jev at all five yes/no / choice steps (word checker,
sentence judge, fact checker, fill-in naturalness, real word); plan in docs/model-bakeoff.md "Jev PoC". **Next up: Jev on the
word checker, then the sentence judge — blocked on the founder adding `TYPESAFE_API_KEY`.** Diagrams reorganised: one per user
flow, one per eval (diagrams/README.md).
**2026-10-01 (TD-20):** sentence-judge eval built and run (120 items × 6 models, $0.68). All models catch clearly
wrong sentences; deepseek-v4.1-flash leads provisionally. 57 answers are Claude's labels (founder's call for now) —
**next: a human looks at the 16 disputed items (~5 min), then pick the judge model.**

**Engine + reader (D40/D41, live 2026-09-26):** one model call places words three ways —
SUBSTITUTE, REPHRASE, or a SUPPLEMENT note (general background, inline, code-checked) —
aiming for one word per ~120-word stretch; judges stay, a rejected word reverts its
sentence (no re-runs). Reader: highlight + margin bracket per tier (green / blue / yellow;
founder's neon palette in dark mode; Figma "D" bar shapes, UX-13 done), tap a bar for a hint, tap a sentence for the
original, tap a word for its meaning. Safari shares are cleaned by Mozilla Readability.
**Top open problem: density** — ~1.5–2 words per article; the model under-attempts and
the checker rejects about half of its in-text words (backlog UX-1; test models via TD-13).
**2026-09-28 (D50, UX-15):** Siri capture built — "Hey Siri, add a word to RetAIn" → "Which word?"
(Apple allows no free word inside the trigger phrase). **Works on the founder's phone
(2026-09-30).** Still untested: locked phone, time to answer on a new word.
**2026-09-28 (UX-14):** home-screen widget "Today's words" built — 5 learning words a day,
one at a time with meaning, › to advance; verified on the founder's phone. Bottom row reads "Today's words · n / 5".
**Next up:** founder's call on stretch length; model evals on surviving words per article.
**2026-09-27 (D48, UX-4):** word cards built — Wiktionary stored on the Mac mini
(`data/dictionary/wiktionary.db`), meanings in Wiktionary order, model-written examples, one
shared card per word; unknown words checked by the model, nonsense saved "unverified" and kept
out of rewrites. Reader word tap → card in a bottom-half sheet; widget shows the first meaning
+ "+N more" and opens the word. **Word-only prompts** (no definitions to the writer/judge)
passed the golden-set eval on quality but ran ~2.5× slower because OpenRouter routed them to a
slower host. **2026-09-28 (D49):** fixed — OpenRouter host order + a Flash-Lite race;
word-only prompts are now live. Watch speed with `python -m service.speed` (from `src/`).
**2026-09-27 (sharing, D45):** every app's Share button should work — one source at a time.
Sharing is now one reader per source behind a router (`ios/RetAIn/Shared/Sharing/`): selection,
Safari page, plain text, Reddit (post or the linked comment), any web link (Chrome) — all
verified on device. Facebook (D46) built: public posts read; private groups / friends-only
posts get specific messages; verified on device. X (D47) via oEmbed, verified on device —
long posts arrive cut; the sheet points to Safari, which gets the full post.
**2026-09-30 (D52): Reddit and Facebook link reading paused** (terms risk before launch) — their
links now say "Copy the text instead"; the readers are kept, one line each to switch back on.
X's terms risk is still accepted while the founder is the only user — **revisit before anyone
else installs the app, TestFlight included** (backlog AD-10). Open bug: date-only
publish dates show a day early (TD-15).
**2026-09-27 (D44):** Safari shares keep page metadata (byline, site, date, sub-headline)
out of the body and show it as a reader header; never sent to the model. Verified on device.
**2026-09-27 (D43):** notes may now sit in a stretch that already has a word (max one
note per stretch). Open: empty stretches get no second chance (gap-fill call proposed),
and most notes die on "needs exactly one marked word".

**2026-09-26:** founder signed in with Apple on the real build (account
u_152716…, nurgazy7@gmail.com); first transform on the real account ran; account seeded
with the 50 words from data/words.json (+ his own "adversity"). **2026-10-07: trimmed to his
own 15 captures** (log entry that day). `data/service.db` was
tracked in git by mistake — now untracked and ignored (history still contains earlier
copies; founder decided 2026-09-26 not to purge).

**Start here (new session, any model):** read this NOW block, then `docs/backlog.md`
(pending decisions DEC-1..4 at the top; epics TD/MO/UX/AD), then PRD.md decisions D34–D39.
Working agreement: commit locally as work lands, push in batches at milestones and say
so; no `rm`; no installs without asking; product decisions discussed before code;
architecture choices proposed to the founder before code (he wants to learn them);
restart the service after any `src/`/`prompts/` change, unasked.
- Figma: remote MCP server installed at user scope and authenticated (2026-09-26); tools
  load only in sessions started after that.
- Service: launchd `com.retain.service` → http://127.0.0.1:8585 and
  https://rays-mac-mini.tailb493b3.ts.net (Tailscale Funnel). Restart:
  `launchctl kickstart -k gui/$(id -u)/com.retain.service`. Log: ~/Library/Logs/retain-service.log.
  Tests: `.venv/bin/python -m pytest -q tests`. DB: data/service.db (gitignored).
  Secrets in .env.local (`RETAIN_DEV_TOKEN` for curl/simulator; `RETAIN_ENGINE_MODE`
  defaults to `sentence`, `rewrite` restores D36).
- App: `ios/RetAIn/` — `xcodegen generate`, then `xcodebuild -project RetAIn.xcodeproj
  -scheme RetAIn -destination 'platform=iOS Simulator,name=iPhone 17' build`; unit tests
  need `TEST_RUNNER_RETAIN_DEV_TOKEN=<token>`; UI test drives Safari (see
  UITests/SafariActionTests.swift). Device builds: full project from Xcode GUI (team
  UKGU6PX43H, paid) or `project-device.yml` variant headless (no entitlements, dev token).
  Founder's real account exists (Sign in with Apple) with 51 words.
- Engine: `src/generate.py` (`generate_piece`, `sentence_guard`, judges), prompts in
  `prompts/`; measurement harness `src/g2_wordfit.py` on `data/g2-pieces/`.

**Digest server status:** `src/serve.py` still runs (launchd agent, Tailscale) and becomes
the host for Spike S0's `/transform` route. Fetchers, calendar slots and editions are
retired but not deleted.

**Backlog (docs/poc2-transform.md §8) — Phase 0 gates, then Phase 1 rulings, then MVP.**
Founder ruling D35: technical feasibility is the PoC 2 gate; the 14-day invocation
count keeps running as an observation only.

**Backlog restructured 2026-09-26 into four epics — Tech Debt / Monetization / UX /
Administration — with a "Decisions pending" table on top (**docs/backlog.md**).
Recommended first moves: AD-2 privacy policy, AD-3 account deletion, UX-3 first-run —
all needed for TestFlight and none waits on a decision.**

**Next up (in order):**
0. **G1 — simulator half DONE.** Safari action extension reads the page via JS
   preprocessing, sheet over Safari, 4.9 s transform, 55 MB peak, app-group handoff
   confirmed (spikes/g1-extension/, UI test drives Safari). **Remaining: native-app
   share payloads + device memory — needs the phone + Apple ID in Xcode.**
   **G4 competitive scan DONE** → docs/competitive-scan.md (gap is real; neighbours
   monetise poorly).
   **G2 DONE, result is the new top risk:** on the founder's 5 real pieces, substitute
   mode finds ~1 slot/piece (2.4 marks/1,000 w, verbatim text); rewrite mode reaches
   8.1/1,000 only by inventing clauses on news ("he said with characteristic candor").
   Compare page: output/compare-transform.html. **Ruled → D36:** rewrite mode on
   Gemini, fidelity relaxed (phrasing may be added, facts/quotes/attributions may not),
   disclaimer rewritten; no costlier model. **D37:** link intake out of the MVP.
   **G3 DONE** → docs/link-intake-legality.md: Reddit `.json` dead + API excludes
   monetised apps; X free tier gone, oEmbed truncates; recommendation = selected text
   for Reddit/X, in-Safari extension for articles. **Founder ruling → D37.**
1. **S0 — DONE end to end (2026-09-24).** `/transform` + `POST /api/transform` live on
   the always-on server; the founder built the clipboard-based "RetAInize" Shortcut and
   a real run from the phone produced a 3-word piece in the ledger. **The 14-day "do I
   reach for it?" count starts today.** Recipe + the "Limit IP Address Tracking" gotcha
   in docs/poc2-transform.md §7 S0. Text only until the founder rules on URL fetching.
2. **P1 DONE — PRD §8 rewritten to the PoC 2 MVP** (surfaces, engine with gates, service,
   economics ≈ $0.003/transform, proposed TestFlight metric). P2 monetization deferred by
   founder until usage data; **P3: founder sets thresholds.**
3. **M1 transform service — BUILT AND RUNNING (2026-09-24 evening).** `src/service/`
   (FastAPI 0.141 / uvicorn / PyJWT, `.venv/`, `requirements.txt`); launchd agent
   `com.retain.service` on port 8585 (log ~/Library/Logs/retain-service.log); SQLite
   `data/service.db`. Verified by curl with the dev token: 401 without auth, 50 seeded
   words, 422 on short text, transform → SSE phases generating→checking→regenerating→
   repairing→done → piece in 7.2 s, 8 itemised model calls = $0.0038, tap recorded,
   word card created, in-flight piece re-queued after a restart. Sign in with Apple is
   coded per Apple's rules but untested until the app exists (M2; bundle id assumed
   `com.retain.app`, set `RETAIN_APPLE_BUNDLE_ID`). **Remaining: Tailscale Funnel** — the
   CLI hung silently on `tailscale funnel --bg 8585`, which usually means Funnel/HTTPS
   isn't enabled for the tailnet yet (founder: admin console).
4. **M2 iOS app shell — BUILT (2026-09-24/25), simulator-verified.** `ios/RetAIn/`
   (xcodegen project; app + share extension + Safari action + unit tests + UI test).
   Screens: Sign in with Apple (+ Debug dev-token entry), Words (add / swipe lifecycle),
   My Reads, RetAInize paste box with "transform what you just copied?", Settings.
   Shared: API client with SSE phase stream, keychain session shared via the app group
   (simulator fallback via app-group defaults), reads cache, the product sheet, both
   extensions (single word → capture, text → transform). Verified: unit tests pass against
   the live service (transform → phases → piece → tap → list); in-app paste produced a
   3-word piece in 6.9 s; Safari UI test (More → Share → RetAIn → sheet) produced a 2-word
   piece in 6.4 s. **Not yet verified: Sign in with Apple on a device** (needs Apple ID in
   Xcode + phone) and **Funnel HTTPS** (founder ran the command; status unknown to me).
   M3/M4/M5/M6 are largely covered by the shared sheet and extensions; what remains for
   them is device validation of native-app share payloads and capture polish.
   **Device results (2026-09-25, founder's iPhone 16 Pro):** spike share extension from a
   native app — payload `public.plain-text` (639 / 742 chars), launch 17–18 ms, peak
   49–56 MB, 8–9 s end to end via Tailscale → G1 (b) and (d) answered. **M2 app installed
   on the phone by the assistant via devicectl** (device variant: team UKGU6PX43H, no
   entitlements — Apple confirms personal teams can't sign Sign in with Apple; App Groups
   worked for the spike via Xcode's GUI but not headless). Funnel live:
   https://rays-mac-mini.tailb493b3.ts.net.
   **Founder to-dos:** paid Apple Developer membership (waiting on Apple for the team id
   → Sign in with Apple, App Groups headless, TestFlight); P2 monetization; P3 thresholds;
   **density idea (founder: "a creative task, later")**. Tailscale "Launch at login" ✔
   (2026-09-25) — server survives a Mac reboot.
   **Working agreement (2026-09-25):** commit locally as work lands; push in batches at
   milestones and say so; no `rm`, no installs without asking (these are the founder's
   global "ask" rules and they are what triggered the overnight approval prompts).
   **M2 VERIFIED ON DEVICE 2026-09-25 05:28 UTC:** share extension from a native app →
   new service over HTTPS → 828-char plain-text payload → 3 words in 2.7 s, $0.0016,
   diagnostics stored in `pieces.meta`. (Device build: `project-device.yml`, Debug server
   must be the Funnel URL, not 127.0.0.1 — first attempt failed on that.) M3 (share-sheet
   sheet) therefore verified on device; M4 (Safari) and M5 (single-word capture) await
   the founder's next two shares. **05:34 UTC: second device share (1,532 chars plain
   text from Safari as a selection → 2 words, 11 s, a tap recorded) and M5 capture
   verified ("remain" added with a generated card, $0.00005).** M4 (Safari page action
   via JS preprocessing) still unproven on device — the founder's Safari share used the
   text path.
   **06:44 UTC: M4 VERIFIED ON DEVICE** — Safari page action on a TechCrunch article: JS
   preprocessing delivered 3,673 chars of page text (`types: com.apple.property-list`,
   `pageChars: 3673`), 3 words in 10.6 s, $0.0073. The plain "RetAIn" share entry from
   Safari also received the page (3,344 chars). Newly captured "remain" was placed first
   in the next piece (fewest-servings-first sort working as intended).
   **All build items M1–M6 are now verified on the founder's phone over HTTPS.**
   **Overnight 2026-09-25 (founder asleep) — all 8 backlog items shipped, tested, on the
   phone** (spec §8 "Overnight backlog" has the per-item detail): diagnostics + 25-word
   minimum for shares; **sentence-scoped engine mode is now the default** (mechanical
   sentence guard, edited sentences underlined; 2.4 words/1,000 vs 5.6 for rewrite —
   founder ruling needed); foreground refresh; per-call latency (model time ≈ 100%,
   judges now parallel); popup stats + "Got it"; dark mode; pytest suite (7 green);
   spend in Settings. Unit tests 3/3, UI test green, service tests 7/7.
   **Morning decisions for the founder (independent):** (a) density: keep sentence mode
   at ~1 word/piece, revert to rewrite, or a middle setting; (b) retry the Reddit comment
   share (diagnostics now logged); (c) Launch Tailscale at login; (d) paid Apple
   Developer membership: **ruled D39, individual enrollment; founder enrolling, then
   sends the Team ID → set it in project.yml + project-device.yml**; (e) which app the earlier shares came from; (f) cap input
   length for long pages (10–14 s) or accept; (g) retire the digest server + shortcut?
   **Morning 2026-09-25:** founder's Reddit share arrived as `public.url` only →
   "Only a link arrived" message shown as designed; Reddit routes = select-text or
   Copy-text → clipboard offer (D37 stands). Four browser articles transformed today
   (page text 3.7–6.3k chars, 1 word each under sentence mode; **browser = Safari**,
   founder-confirmed). Copied text from any app works (founder). Founder: membership
   pending team id; density idea coming; earlier-share provenance dropped.
5. **Next:** M8 monetization (blocked on P2) and M9 TestFlight (blocked on paid Apple
   Developer membership + P3). Daytime polish candidates: native text renderer,
   readability-style page extraction, Sign in with Apple device test once the
   membership exists →
   M8 monetization (needs P2) → M9 TestFlight (needs P3 thresholds + paid Apple
   Developer membership for App Groups on device and TestFlight).
5. Parked (Horizon 3): proprietary generator, Safari web extension in-place, screenshot
   OCR, Android, link intake (D37).

**Machine setup note:** work laptop pushes via SSH alias `github.com-retain`
(dedicated personal key `~/.ssh/id_ed25519_retain` — revoke from GitHub settings when
vacation coding ends). Home Mac: clone normally with personal credentials; recreate
`.env.local` (4 API keys — gitignored, never on GitHub) and `data/retain.db` refills
itself via the fetchers.

### 2026-12-18 — Daily streak greeting (D104, UX-25)

- **Idea (founder):** greet the reader with the streak on their first open of the day, from his 6 Dec notebook-look draft
  (flame with the number, month calendar, one button). Spec agreed: once per day (4 am, D51); opening doesn't count
  (D74, his question "so our streak is opening the app?" answered: no, practise or read); a lost streak is still greeted,
  kindly; the celebration when the streak extends waits for the D87/D88 end-screen slice.
- **Figma:** retain-035 (six states in the v2 look); founder edited the copy by hand ("Practise to make it 13.") and chose
  to skip the first-ever open. After the first build he disliked the tiny flame under the date (read as a dot, pushed the
  date up): retain-036 drew four ways; he picked **B, a coral flame on each streak day's corner**. Streak drawing moved to
  the bridge's `lib/retain-streak.js`.
- **Built:** server `stats.user_stats` adds `active_days` (test added; pytest 182 pass). App `StreakGreeting.swift`
  (flame, calendar with bands, month arrows from the first month that counted, `StreakGreetingGate` once per server day
  after the event queue flushes); simulator greets only with `-streakGreeting` / `-streakDemo`. UI test
  `StreakGreetingScreenTests` (3 pass); `PointsScreenTests` and `WordAnatomyScreenTests` still pass.
- **Assistant's calls (founder can object):** full stops on every line; "You practised today…" when today counted by
  practice rather than a read; week start follows the phone's region; "skip until something has ever counted" rather than
  only the first open.
- Delivered direct; founder: "it worked" (then the flame change), "screenshot looks good". Merged to `main` and pushed.
- **Open:** the real once-a-day greeting not yet seen on the phone after the flame change (it already showed today);
  check on the first open after 4 am, 12-19.

### 2026-12-18 — Word anatomy on the word card (D103, UX-38)

- **Idea (founder):** use the card's big headword to show how the word is built. Figma retain-034: option A, "seams"
  (joined word, a coloured bar and a gloss under each part, then *literally …*). Hyphens, not ROOT/SUFFIX labels
  (founder delegated the call).
- **Data:** a research sweep found the facts are a solved problem: Etymikon (CC BY-SA 4.0) has parts for 185 of the 271
  saved words' cards. MorphoLex-EN ruled out (non-commercial licence). Lining Latin parts up with English spelling and
  glossing them needs a model, as its own step (the save mustn't wait).
- **Eval first (D55), as the founder asked:** golden set of 65 of his words (`data/evals/golden/anatomy.json`), drafted
  and reviewed by Claude at his request; 5 models; answers blind-graded by a fresh Claude Code agent. DeepSeek v4.1
  Flash 46 good / 2 misleading / $0.10 per 1,000 words; Gemini Flash-Lite 32 / 2 / $0.25; Gemma 20 / 5; GPT-5.4 nano
  17 failed; Qwen 3.8 Flash gone from OpenRouter. The first rule (never correct the facts from memory) was dropped: the
  misleading answers came from trusting a wrong gloss (supplant), and true corrections were good (affable). D103 logged.
- **Built:** `src/service/anatomy.py` (facts, message, parse, code checks, write, backfill), `lexicon.anatomy`, a
  background job after each save, `anatomy` on every card; app `AnatomyHeadword.swift` (a custom layout keeps the word
  joined and nudges glosses apart; long words step down a type size). Glosses keep their first sense only (22 stored
  ones trimmed). Backfill: 144 of 271 cards show anatomy, $0.014.
- **Tests:** pytest 181 pass (5 new in `tests/test_anatomy.py`); UI `WordAnatomyScreenTests` (acquiesce shows parts,
  clout stays plain) and `LongCardScreenTests` pass. Delivered direct; founder: "works well". Merged to `main`, not pushed.
- **Open:** ~3 in 65 mislead (supplant every run); a newly saved word's anatomy shows after the word list refreshes, not
  on an already open card (not checked on the phone); Etymikon credit (AD-9). Evals sheet rows added (1.8, E12).
  Wiktionary fallback for the 86 cards without parts: declined by the founder.

### 2026-12-14 → 18 — Practice: 5 of each (D101), the score at the end of the stroke, clue cards and the wrong try (D102)

- **D101 (12-14, founder):** today's goal is 5 of each exercise; XP only for each exercise's first 5 words a day (at
  most 165); no XP for reads or the day's first activity; a perfect day is every goal answer at its top score
  (`points.PERFECT_DAY`), counted on Profile. History rescored. Practice home redrawn from the founder's Figma V2.
- **D98 amended (12-14):** the XP chip left the exercises; today's XP and the best-day medal sit at the end of the
  exercise's highlighter stroke (`ExerciseScore`), "+N" rising after an answer; a tap still opens Profile.
- **12-15, founder's Figma notes:** Hangman polish (retain-029); an exercise tile gets its tick once its share is in
  (D101 (7) amended), sized to the Figma tick (12 pt heavy in a 16 pt box).
- **12-17 → 18 (D102), three Figma rounds, "B" each time:** fill-in clues as labelled rows (retain-031); Hangman's clue
  card with the note from the start, the hint = the sentence (retain-032); a wrong fill-in try as a Not quite verdict
  with the wrong word's meaning and Try again, the word on a light red highlighter (retain-033). The tap-to-see popover
  and the red pencil strike are gone (`PencilStrike` removed). Data model unchanged (checked: every try is a row in
  `practice_attempts`, XP reads the first try and any hint).
- **Tests:** UI `PracticeScreenTests` (now walks Not quite → Try again), `SingleExerciseScreenTests`,
  `DailySessionScreenTests` pass. `HangmanNoteScreenTests` fails on the simulator account: none of its 240 words has a
  note (the founder's account has 43), so the note row is unverified in the simulator.
- **Bridge scripts** (in `~/Developer/figma-bridge`, committed there only): retain-030 (fill-in, every state), 031, 032,
  033; Hangman and practice pieces moved into `scripts/lib/`. The bridge logged no run for retain-030 and -032, though
  the founder reviewed both in Figma.
- Merged and pushed to `main` (52a67bc).

### 2026-12-13 — Look v2 (D100) on the other screens, slice 2

- Founder: apply the Balance-inspired look and drawings to the rest of the app, drawing more where needed.
- **8 new drawings** in the slice-1 grammar (`App/Illustrations.xcassets`, assistant's stand-ins like the first 7):
  `illo-explore` (fanned word cards), `illo-reads` (a page + share button), `illo-streak` (a calendar with a
  highlighter run), `illo-xp` (a jar of letter tiles), `illo-welcome` (a page with your words, a card lifting off),
  `illo-working` (the shared page becoming your read), `illo-round` (five ticked cards, a pennant),
  `illo-notebook` (empty states). Letters in drawings now use `Georgia`: iOS's SVG renderer ignored the CSS font list,
  so Hangman's tiles had been sans-serif.
- **Screens:** Words (serif words, Explore as an illustrated card, empty state); word card + preview (as the approved
  sketch: New York headword, examples as serif sentences beside a highlighter bar, serif pills, Mark as retained /
  Delete as plain text); My Reads (illustrated how-to card on top, serif titles); Profile (XP and streak as
  illustrated stat cards, Settings a card); sign-in (welcome drawing); share sheet wait (drawing, slow fade); Explore's
  last card; Practice's exercise headers (small drawing + name), verdicts (filled disc + serif title), Round done,
  "+3 more done", the end screen (as the sketch: stats strip, Back tomorrow pills; which button is primary unchanged,
  D100 open), Nothing to practise. Reader page paper #F7F0DC → #FAF7F0. Shared pieces in `Brand.swift`:
  `TextButtonStyle`, `IllustratedMessage`, `IllustratedRow`, `StatColumns` (stacks as rows at accessibility sizes).
- Assistant's picks (founder may object): My Reads' how-to card shows always, not only when empty; Delete in red
  (the sketch had it grey); Profile shows XP before streak, as before. Visual only: no behaviour, server or data change.
- Not touched (D100 still open): tab bar during practice, answer feedback as a sheet, rarity card, dark mode (the
  drawings have no dark variants yet), Settings (native form). Seen on the end screen: with many "back tomorrow"
  words, Finish sits under the floating tab bar until you scroll (hiding the tab bar in practice would fix it).
- Verified: simulator screenshots of Words, word card, My Reads, Profile, sign-in; the session test's shots of the end
  screen, "+3 more done" and the exercise headers (dev account `dev@local`, not the founder's). New screenshot test
  `testLookV2Pieces` (default, XXXL, AX3) caught three large-text breaks, fixed: the stats strip stacks as rows, the
  verdict disc scales, titles wrap. Unit tests pass except the known `ReaderPopupTests` date failure. UI tests:
  Points, AppTour, DailySession, SingleExercise, Practice, Explore (2), DeleteWord, LongCard pass. Fixed on the way:
  Profile's Settings card read as two buttons; `LongCardScreenTests` had looked for meaning 17's bare text since
  D93 put its label after it (test only).

### 2026-12-12 (later still) — Practice tab: one goal, two ways to reach it (D98 layout, UX-36)

- Founder, from the phone: the tab felt overwhelming, and it wasn't clear that the session and the single exercises
  serve the same daily goal. Diagnosis: the 15 sat inside the session card; "Today's practice" named both the goal and
  the session; four cards of equal weight.
- Built (`App/PracticeView.swift`, layout and labels only): `goalHeader` (TODAY, "N of 15 exercises" + bar, or Done for
  today), session card renamed **Mixed practice** ("We pick the next exercise for you"), **Or pick one** as one card of
  three rows with "N today". Assistant's picks: "Mixed" over "Shuffle" (D99 balances, doesn't randomise); the count on
  the title line (first try put it beside the subtitle, which wrapped).
- Verified: simulator screenshots (done state only: the dev account was past 15); UI tests `PracticeScreenTests`,
  `SingleExerciseScreenTests` (nav title now "Mixed practice"), `DailySessionScreenTests` pass. Delivered direct to
  the phone; founder: "good for now". PRD D98 amended, backlog UX-36, `diagrams/flow-daily-session.md`. Merged, pushed.

### 2026-12-12 (late night) — Phone-driven build loop set up

- Founder wants to build mostly from his phone (talk a feature through, Claude builds and delivers, he judges on the
  iPhone). Researched before building (three passes + local checks), which changed the pasted setup plan:
  - **Build and see:** Apple's command-line tools + AXe 2.2 (Homebrew), not MobileBuildMCP (can't see into web
    views, issue #582; no release since Sept) nor Apple's Xcode MCP (needs Xcode open and a click; on 26.4 can't run
    the app or install it on a phone).
  - **Away from home:** a tailnet-only install link, not TestFlight (10–30+ min, invite failures reported Oct–Nov
    2026). `devicectl` can't reach the phone over Tailscale (needs Bonjour, Apple engineer). TestFlight stays AD-6.
  - **Remote Control:** launchd agent `com.retain.remote-control` (no window, restarts itself), not the Desktop app.
- Built: skill `.claude/skills/ios-loop/` (`sim.sh`, `deliver.sh`, SKILL.md); launchd agents
  `com.retain.remote-control` and `com.retain.builds` (127.0.0.1:8586); Tailscale Serve :8443 (tailnet only; Funnel
  :443 unchanged and returns 404 for builds); CLAUDE.md "Phone-driven loop"; diagram `infra-phone-build-loop.md`.
  Installed AXe 2.2.0, Claude Code 2.1.337 → 2.1.346; project allow rules for xcodebuild, xcodegen, simctl,
  devicectl, axe.
- Verified: the full project (paid team, all 4 targets with App Groups / Sign in with Apple) builds for the device
  headless; simulator script builds, launches signed in, screenshots; AXe reads native screens. **AXe `--web` sees
  nothing in the reader** (it lists only links/buttons/fields), so the reader is checked by screenshot. Install-link
  build exported (2.2 MB) with entitlements intact and served on :8443.
- Then verified with the founder: Remote Control (he answered the one-time prompt; the agent took over; a session
  from his phone read the repo); push on permission prompts on; **Require trusted devices** turned on (was off).
  **First loop test, the founder asking from his phone:** an icon on each one-exercise card (`character.cursor.ibeam`,
  `textformat.abc`, `text.bubble`; Practice tab), simulator-checked (first try's icons too big, fixed),
  `SingleExerciseScreenTests` passes, delivered by **install link** with the phone off the Mac's network: installed
  and seen on the phone. Kept for now (founder: the UI gets a revamp later); merged to `main`.
  **Direct install** then worked on home Wi-Fi (installed and launched), after a fix in `deliver.sh`: its
  connected check used `grep -q` under `pipefail`, so it always read "not connected" and fell back to the link.
- Open: Fill in the word's subtitle wraps to two lines next to its icon. Two-step verification on claude.ai is off
  (suggested). Pushes: none yet; both commits local.

### 2026-12-12 (night) — The session catches up what single exercises skipped (D99, UX-36)

- Founder asked whether D98's design makes sense. Answer: yes (one queue per exercise shared by both ways in; count
  derived from today's answers; XP halving at 5 lines up with 5 of each), with one weak spot: the session's next
  exercise came from done mod 3, so after 10 fill-ins alone it kept rotating and could serve more fill-ins.
- Founder kept the goal as a count (let the reader choose, reward with XP) and agreed to a smarter session → **D99**:
  each card is the exercise with the fewest answers today, ties in the old order. Alone it is the same cycle.
- Built: `DailySession.order` sorts by today's count per exercise (`done(_:)`, new); `sessionStep` unchanged (it
  already skips an exercise with nothing left).
- Tests: unit `PracticeStepTests` 19 pass (1 new: alone it cycles; after 10 fill-ins it alternates hangman / use it).
  UI: `DailySessionScreenTests` first failed on its old strict-cycle check (the dev account had extra hangman answers
  from the single-exercise test, so the session served fill, fill, use it: the new rule working); the check now
  allows repeats until all three kinds have come, then expects the cycle; passes. `SingleExerciseScreenTests` passes.

### 2026-12-12 (evening) — Practise one exercise again (D98, UX-36)

- Founder, after another vocabulary app's Practice screen (a mixed-games card above one card per game): choose the mix
  or one exercise, daily goal either way. Logged UX-36; it reverses D86 (one card only, 2026-12-05).
- Evidence gathered (both accounts, QA included): in the free-choice period one account did a single exercise type on
  15 of 29 days; the other drifted to fill-in (179 vs 17 use-its and 13 hangmans in November). Per minute fill-in earns
  about as much XP as use it (avg 15 s vs 22 s per answer, n = 201 / 84). Founder accepts the drift risk → **D98**.
- Figma: two drafts in Claude's drafts (A rows, B tiles; local components `Draft/Exercise card · row` / `· tile`).
  Founder chose **A**.
- Built: `PracticeView.swift` restores the single-exercise route, its rounds and the "Round done" checkpoint from
  62a24c6 ("Back to exercises" → "Back to Practice"); the three cards sit under Today's practice in the session's order;
  a card with nothing left shows "Done for today" or "Nothing for this one today" and is disabled; the bar in a single
  exercise is today's 15. `PracticeExercise.available`, `title`, `subtitle` added.
- Tests: unit `PracticeStepTests` 18 pass (1 new); the only unit failure is `ReaderPopupTests.testHeaderShowsDekAndSourceLine`
  (a date, Sep 25 vs 26), in a file this change doesn't touch. UI: new `SingleExerciseScreenTests` passes (screenshots
  in /tmp/retain-single-exercise); `DailySessionScreenTests` (now expects the three cards), `PracticeScreenTests`, `SwipeBackScreenTests` session tests pass. `SwipeBackScreenTests.testSwipeBackFromAWordCard` fails ("card didn't open" in the Words tab); inferred, not checked: the row it taps is no longer the first word since Explore words (D97) changed the tab's top.
- Not done: the single exercise screen's title is still "Practice"; no end screen when the 15 are reached inside a
  single exercise (the tab's card shows it as done).

### 2026-12-12 (closeout follow-up) — Embedding calls now in the cost log (D97)

- Closeout found the one model step whose spend wasn't visible: the deck's BGE embedding calls. Founder: "we should
  track the cost - no doubt". `embed.embed` now returns OpenRouter's usage (tokens, billed `usage.cost`, provider,
  ms); `discover._profile` writes a `calls` row (purpose `discover-embed`) against the reader's day, so it counts in
  Settings' spend. Test checks the row; 174 pass. Service restarted, healthy.
- Real check on a scratch copy of the database (cache emptied): 25 words, 291 tokens, $0.0000029, DeepInfra, 588 ms,
  logged. **Earlier estimate of ~$0.0001 a word was ~1,000× too high**; corrected in the PRD (D97 note),
  architecture, diagram, code comment and the evals sheet (row 8.2). `src/evals recommend embed` prints the billed
  cost too.

### 2026-12-12 (closeout) — Explore words closed out (D97); closeout skill

- Founder: docs had gaps after "done" (architecture had no section until asked). Built a global `closeout` skill
  (`~/.claude/skills/closeout/`, runs only on `/closeout`) and a Closeout section in `CLAUDE.md` listing each doc, what
  triggers its update, the verify commands and the outside items. Researched first: community wrap-up skills (fotoflo
  `done`, vishalsachdev `wrap-up-session`), Definition of Done, docs-as-code drift guidance.
- First run, on Explore words: `docs/architecture.md` section (added earlier today); NOW block rewritten to the current
  state; backlog UX-34 (on the phone 2026-12-12; its "skipped never returns" check amended for Skip for now), UX-3 (no
  first-run gate for now), AD-9 (Wiktionary credit); diagram status; `CLAUDE.md` key documents (`data/discover/`, the
  recommender eval). Stale code comment found: `src/evals/recommend.py` calls the synonym order "today's deck".
- Founder tested the deck on the phone (2026-12-12): mechanics fine; asked for scrolling long cards and filled badges
  (both built and pushed).

### 2026-12-12 (late) — Explore words: long cards scroll, filled corner badges (D97)

- Founder QA: does long content scroll; edge cases; Retain badge should be blue, Skip barely visible.
- Card content now scrolls inside the card when it overflows (fade at the foot, "Because you retain…" pinned below);
  a drag's direction is locked at its start: sideways swipes, up/down scrolls. The word follows the text-size
  setting (capped at 72 pt, shrinks to fit long words). Badges filled (RETAIN brand blue, SKIP grey) and moved to
  the corner the card swings away from, so the word stays readable (a 17-letter word can still sit under one).
- Worst case checked with a debug-only demo deck (`-exploreDemo`, `App/ExploreDemoCards.swift`: the longest word
  and meaning, 3 similar words, a full origin; no server calls): UI test `testLongCardScrollsAndStillSwipes` passes on
  iPhone 17 and on a new iPhone SE simulator ("RetAIn SE") at default, XXXL and accessibility-large text. The card
  stays above the buttons, scrolls to the origin, and a sideways swipe deals the next card.

### 2026-12-12 (later) — Skip for now (D97)

- Founder: the three verdicts differ in permanence; I know it is final, skip should be temporary. Assistant pushback
  (agreed): keep the left swipe on Skip, not I know it. The fast gesture gets used carelessly, so it should be the
  reversible one; a careless "known" would hide words forever and push the level rarer (0.1 per known in the last 20).
- Built: `discover_seen.skips` (migration; your 3 earlier skips count as one each); a skipped word is dealt again after
  `SKIP_BACK_DAYS` = 30 through the normal order and is final at `SKIP_RETIRE` = 2 skips; the latest verdict and
  source are kept. App: Skip for now | Retain it, then I know it full width (secondary).
- 174 service tests pass (1 new); service restarted, healthy; Explore words UI test passes, screenshot checked.

### 2026-12-12 — Explore words: taste and horizon mix (D97)

- Founder: mix taste words (play to the reader's interests) with random words (widen their horizon); 1:1 for the
  first ~100 swipes so both kinds get enough swipes to compare (at 4:1 only ~20 horizon cards in 100), then set
  the ratio from retain rates. "Random" means random at the reader's level, which is the old level order, so
  horizon cards are what the deck already dealt.
- Built: `discover._taste` (BGE vectors, `baai/bge-large-en-v1.5`; each pool word scored by its 3 nearest of the
  reader's words + 0.5 × closeness to their level, as in the hidden-words test) replaces the synonym "neighbours";
  `_horizon` is the old level step; `next_cards` deals community, then the `MIX` pattern ("taste", "horizon"), one
  filling when the other runs out. Sources recorded per swipe: community | taste | horizon.
- No near-twins: one taste card per word of yours, and none within cosine 0.75 of a card in the batch or still on the
  phone (BGE: rebut~refute 0.88, breather~lull 0.79, abate~pacify 0.73; random pairs' 99th percentile 0.64). The
  first preview of your deck had rebut, refute, rebuke together; now rebut, emphatic, breather, resolute, instigate,
  begrudge. Word-family matches (emphatic ← emphatically) stay in until your swipes say otherwise.
- Vectors: pool from `data/discover/emb/baai__bge-large-en-v1.5.npy` (gitignored; `src/evals recommend embed` rebuilds
  it); your words outside the pool embedded once into a new shared table `word_vectors` (yours: 16 words, ~$0.002;
  first deck call 0.7 s, then 0.02 s). Embedding down → horizon cards only.
- `GET /v1/discover/next?exclude=` takes the words the phone holds (the app sends its queue), so a refill doesn't
  resend them. App: taste cards show "Because you retain X" and save with "via X".
- Readout: `.venv/bin/python -m src.service.discover mix <user_id>` (retain rate per source; empty so far).
- 173 service tests pass (6 new); service restarted, healthy; Explore words UI test passes. Not on the phone yet.

### 2026-12-11 — Discover words: swipe deck proposed (D97); pool measured

- Founder idea: a Tinder-style deck of word cards to find words inside the app. Agreed: onboarding (UX-3's 20 words) +
  always-available; no daily cap; Skip (left) / Retain it (right) / "I know it" (button, logged, not added to Words, the
  assistant's default); community words from day one (≥ 5 readers and in the pool), then neighbours of the user's words,
  then the pool at the user's level. PRD D97, backlog UX-34 (deck) + UX-35 (discourage hoarding, design later),
  diagram flow-discover-words.md. Competitive check: wrd, Vocabulary Builder, Leern, Swipery already ship swipe decks.
- Pool builder `src/service/discover.py` (Wiktionary × wordfreq family Zipf 2–4, lookup's own name/form rules, no
  offensive / slang / regional main senses): 117,764 candidates → **32,073 words** in 16 s (uncommon 20,763,
  occasional 11,310; nouns 63%). Sample of 50 (seed 7): mostly technical, taxonomic, transparent derivatives or brands
  (platelet, zander, grandly, bugatti); about 1 in 4 deck-worthy (assistant's read, not founder-checked). Code filters
  (derivatives, "genus/Of or pertaining to" glosses, compounds) cut it to 16,964, but drugs, chemicals and loanwords stay.
  The first Wiktionary sense is sometimes the wrong one for a pool row (bazooka: "a primitive trombone").
- Neighbours (synonyms of the founder's 235 words, not already saved, in the pool): 307; in a 30-word sample about
  two thirds are deck-worthy (chide, countermand, bugbear, godsend, purportedly), some too easy (cheerful, unsafe).
- The card's "Origin" line: Wiktionary etymology is **not** stored (`dictionary._trim` drops it); it would need a rebuild
  of `data/dictionary/wiktionary.db` from the dump on disk.
- Open for the founder: how the pool decides "worth learning" (a model judge over the pool once, with a golden set
  per D55 and Jev per D54; or a licensed curated list, research first). Service and app work wait on it.

### 2026-12-11 (later) — Recommender test, Origin line, decisions (D97)

- Founder: numpy + test spend approved; "I know it" recorded only; no first-run gate (onboarding later); no XP for
  swipes; show the Origin line on trial. The deck's x/20 counter removed (it was first-run UI).
- Pool embedded with three OpenRouter models (gemini-embedding-001, text-embedding-3-small, bge-large-en-v1.5;
  110–130K tokens each, ~$0.02 total; cached in data/discover/emb/, gitignored). `src/evals recommend run`: the
  founder's 219 pool words, 5 folds, ~6,300 candidates each. Taste+rarity (BGE) recall@500 31.5% vs rarity-only 14.2%
  vs synonyms 11.4% vs random 6.4%; median rank top 17–19% vs 28%. **Top 100 is noise** (5.5% vs 5.0% = 12 vs 11
  words). Report: data/evals/recommend-2026-12-11.json. Proposed: ship taste+rarity (BGE) and interleave with
  rarity-only, tagged by source, then compare retain rates after ~100 swipes. Waiting on the founder.
- Origin: `discover origins` reads the dump (5 s) → data/discover/origins-2026-12-11.json (6,128 of 6,474 words);
  the card shows the first sentence, cut at a comma ≤ 160 chars (median 109). Some say little ("First attested in
  the early 15th century."). Tests 168 passed; service restarted; UI test passed with the Origin section showing.

### 2026-12-11 (late) — Explore words in the app (D97)

- Founder: the deck lives in the Words tab behind an **Explore words** button; its order should learn the reader's taste,
  not just synonyms → embedding recommender agreed (PRD D97), behind a hidden-words test (219 of the founder's 235
  words are in the pool). Embedding research: OpenRouter has an embeddings endpoint (existing key, no new library;
  Gemini embedding ~$0.15–0.20 per 1M tokens, the pool ~200K tokens); local alternative Qwen3-Embedding-0.6B
  (Apache-2.0) needs PyTorch. numpy (not installed) needed for the vector maths: asked.
- App: `App/ExploreView.swift` (deck: top card draggable with a RETAIN/SKIP stamp, the next card behind; Skip /
  Retain it / I know it buttons; the next two cards' examples written ahead via POST /v1/lookup; 20-word counter on
  the first run), `DiscoverDeck`/`DiscoverCard` models, `discoverNext`/`discoverSwipe` client calls; Words tab button
  under Add, full-screen cover. Build succeeded; UI test `ExploreWordsScreenTests` passed (opens, checks the buttons,
  a short drag springs back, closes; swipes nothing, so nothing recorded on the account).

### 2026-12-11 (night) — Discover service built (D97)

- Profanity check of the 6,474 kept words against every English Wiktionary sense tagged vulgar/offensive/derogatory:
  16 hits, all on minor senses; the card's chosen meaning is clean for 14. Hand-excluded: puto, minx, spook →
  **6,471**. Limitation: the dump has English entries only, so foreign-language vulgarities (puto) can't be caught by code.
- Service: `discover_pool` (loaded at startup from the newest `data/discover/labels-*.json`; upserts, never deletes;
  only the newest build is served) and `discover_seen` (one row per reader and word). `GET /v1/discover/next?limit=`
  → community (≥ 5 other readers, in pool) → neighbours (synonyms on the reader's cards, newest word first) → level
  (median rarity of the reader's carded words, 3.5 if none, 0.1 rarer per "I know it" in the last 20; seeded shuffle of
  the 200 nearest). Each card = the lookup card (no model) + `sense` to show + source/readers/because; `words` = the
  reader's word count for the 20-word first run. `POST /v1/discover/{word}` {verdict, source, via}: retained → the
  normal add-word path (D95; a neighbour keeps `via`); skipped/known → recorded only.
- Tests: 10 new (tests/test_discover.py; a 16-row pool from the real labels in conftest); full suite 167 passed.
  Server restarted, healthy; on the founder's account the deck opens with boon, godsend (← windfall), absolve,
  exonerate (← vindicate), indefensible (← untenable).

### 2026-12-11 (evening) — Discover pool labelled (D97)

- Founder asked why not let Claude label the pool directly: agreed. It is a one-off curation, checked by sampling its
  output, not a model step that runs per request, so D55's eval set doesn't apply; the result is a stored list.
- Pilot (500 words, two Opus agents, rubric + 20 anchors): 98% verdict agreement on 50 shared words; 19% kept; founder
  reviewed 50 (25 keep / 25 drop) and agreed with all. Sonnet on the same 500: 94% agreement with Opus, mostly over
  words whose first Wiktionary meaning isn't the everyday one → rubric v2: never drop for that, name the meaning to show.
- Pool fix: inflections that keep their own meanings (briefed, swept) are dropped unless more common than the base
  (intoxicating stays); 32,073 → 30,450 (fluted, commanding, stumped lost).
- Full run (founder-approved): 102 Sonnet agents × 300 words, ~60 min, ~8.9M tokens on the Claude Code plan, 0 redo.
  **6,474 kept (21.3%)**; drops: derivative 6,107, basic 5,504, technical 4,574, obscure 3,306, brand 2,014, species 1,425,
  loanword 991, offensive 55. 2,663 keeps show a meaning other than Wiktionary's first (15 checked, all sensible:
  funnel → "to channel", verge → "an extreme limit"). Founder approved the card showing the labeller's meaning.
- Opus spot-check, 300 random words: 93% verdict agreement; of Opus's keeps Sonnet kept 84%, of Sonnet's keeps Opus
  agreed with 79%; same meaning on 40 of 46 both-kept. Disagreements are mostly taste (amulet, devise, hush, squat);
  one clear miss: *puto* kept (a rice cake; also a Spanish vulgarity). Skip handles the rest.
- Saved: `data/discover/labels-2026-12-11.json` (all 30,450 with verdict, reason, meaning, gloss), `rubric.md`, `anchors.json`.

### 2026-12-10 — Spelling check live (D96)

- Answer key reviewed by Claude at the founder's request: 7 of 134 judged items changed (*tromple* → trample;
  `expect.also` for ties like *alusive* → elusive/allusive and forms like *sycophantt* → sycophants).
- Eval runs (~$0.014): Gemma 4 26B 90% / 8 wrong corrections; Jev 1.13 79% (≥ 0.7: 87% / 3); Flash-Lite 85% / 10.
  Gemma + Jev agreeing (Jev ≥ 0.7): 90% / 1 wrong correction / 8 of 78 typos left Unverified. Founder picked it.
- Built: `dictionary.judge_spelling` (both judges in parallel), `build_card` returns the corrected word,
  `words.typed`, the card's "you typed" line on its own row (beside the word it squeezed *camaraderie* into
  two lines), the Unverified text "Sorry, we couldn't find this word's meaning". Tests 157/157; UI tests
  AddMisspelling + AddThenOpenCard pass. Live check (dev account): *aucpicious* → auspicious (0.96 s),
  *impervias* and *zzqx* → Unverified (~0.5 s), *belabor* kept (0.01 s).
- Data: backup `data/backups/service-2026-12-10-before-d96-fix.db` (now gitignored); the founder's
  *unincumbered* row renamed to *unencumbered*, typed kept. The founder had already deleted *jumbatron*; its shared
  AI card (lexicon 283) was deleted on the founder's yes, with the founder's old *jumbatron* row and the test word
  *witchcraft* (typed *wichccraft*), their history and events (backup first). The *witchcraft* Wiktionary card stays (shared).

### 2026-12-06 — Word card declutter + tappable similar words (D92)

- Founder: the card was busy (part of speech, pills, 2–3 examples per meaning, all at one weight). Built in the app first (cheaper than
  Figma; the founder reacts in the simulator): meanings grouped by word type, one example with the word highlighted (the stem rule finds
  it in 795/805 first examples before the "-e" tweak), "N more examples ⌄" link (founder asked for a chevron and more room), similar words
  as a quiet line, then (founder) as tappable pills; "Seen in N reads" removed (founder).
- Synonym popover (option A, founder): `GET /v1/lookup` (local Wiktionary, 0.11 s) + `POST /v1/lookup` (writes examples once: 1.6 s on
  *churlish*); 745/751 synonyms found. `words.via` records the card a word was added from. `FlowLayout` moved to `Shared/UI` (the share
  extension compiles the card) and now wraps an over-wide item inside itself.
- Tests: server 148/148; iOS unit 104 passed, 1 skipped, 1 known failure (ReaderPopupTests date); UI tests for "more examples" and the
  synonym popover pass (the popover test doesn't tap Add, so nothing was saved; it wrote *submit*'s examples once, ~$0.0001).
- Not checked: Add from the popover end to end in the app (server test covers it); dark mode.
- D94 (founder): Words-tab search falls through to the dictionary (`GET /v1/dictionary`, prefix scan of local Wiktionary ranked
  by wordfreq; compounds and forms dropped after a first real run showed *change-up*, *churning*); rows open `WordPreview` (D92's
  popover content, now shared) with Retain it; unknown words get "Retain it anyway". `preview` events record looks. Server 150/150;
  UI tests for search, delete-via-preview (writes *perspicacious* examples once, ends deleted) and synonyms pass.
- D93 (founder): "Retain it" on every save, "retaining" as the shown status, "Mark as retained", "Retain again"; labels after the
  definition. Unit tests as before; UI tests for synonyms, more examples, watch clips and the retained-word flow pass (that last one
  marks one dev-account word retained and back, as it always has).

### 2026-12-06 — Figma: word card, Daily streak draft; rarity bands (D90)

- Figma (Light screens): the word card now shows *uncouth* (real data; *abdicate* has no synonyms) with D89's synonym pills
  (Light/Chip); new screen "Word card · with your note" (the founder's real note); Light/Dark Note card gained a "Show edit" link.
- Figma ("Claude's drafts"): Daily streak welcome screen (flame with the streak number, month calendar in a paper card, Commence);
  draft components: Light/Streak flame (Digits=1–2 / Digits=3, e.g. 289), Light/Icon/flame.fill, Light/Streak day
  (Missed / Active = a single day, no flame / Streak = a run of 2+, joined by a band / Today / Future). Calendar is illustrative.
  Flame hand-drawn (Figma AI illustration not used: it costs credits). Open: what the flame shows on a 1-day streak.
- Rarity display (D91): brainstormed in Figma (fill/meter ideas rejected as reading like progress; print and book ideas;
  icon + legend popover chosen). Built `Shared/UI/RarityIcon.swift` (RarityIcon drawn in code, RarityButton with a 44 pt tap
  area and a compact popover, RarityLegend); card and Words list use it; `Rarity.dots` removed. Tests: unit 101/102 + 1 skipped
  (known date failure), new legend screenshots at default/xxxl/AX3 (AX3 fixed: icon above text, no clipped words), new UI test
  `RarityLegendScreenTests` passes. Not checked: an AX3 legend taller than the screen inside the popover.
- Rarity (D90, amends D61): "Advanced" named a learner level, not a frequency. Now four bands, one word each:
  Common · Occasional · Uncommon · Rare, 4 dots. `src/service/rarity.py`, `Models.swift`, tests; service restarted, API checked
  (dev account: 139 occasional, 94 uncommon, 1 rare, 1 common). Server tests 145/145; iOS 101/102 + 1 skipped (the known
  ReaderPopupTests date failure). Needs a fresh install from Xcode. Correction: the 235-word account is the dev account; the
  founder's is the 42-word one.

### 2026-12-05 — Micro-interactions: research (D87) and slice 1 (D88)

- Founder: the app should feel crafted like Duolingo, but minimal: no mascot or characters, XP and streak only, sound off by default (D87).
- Research (2 parallel passes; Apple HIG and Family quotes checked): docs/micro-interactions-research.md. Rule: the more often a
  moment happens, the less motion it gets. iOS 17 built-ins cover everything; Pow/Lottie/Rive/Vortex not needed.
- Built slice 1 (D88): `Motion` springs, `SensoryFeedback` meanings, `highlighterSweep` and `pencilStrike` in `Brand.swift`;
  `FillSentence.swift` and `HangmanView.swift` lose their shakes; `PracticeView.swift` adds verdict haptics, page slides, XP roll, hint
  unfolding; `ProfileView.swift` PointsChip rolls its number.
- Tests: 104 pass (unit + DailySession, PracticeScreen, SwipeBack, WriteKeyboard UI tests); screenshots show the sweep and the strike.
  Only failure: TD-15's reader date. Animations and haptics themselves can only be judged on the phone.

### 2026-12-05 — Practice is one card (D86)

- Founder: drop the three exercise tiles and "Words so far today" now that the session exists. Assistant agreed, named
  the trade-offs (D57's free choice gone; one fewer place to mark retained; tests harder to aim). Streak on the tab: not decided, not added.
- Built: `PracticeView.swift` loses the single-exercise screen, its checkpoint, the tiles and the word list; the session
  card is centred and larger. Unused helpers removed (`progress`, `wordProgress`, `isDone`, `withoutFill`, `practised`).
- UI tests now reach an exercise through the session (`UITests/PracticeUI.swift`): `DailySessionScreenTests`,
  `SwipeBackScreenTests` (3), `WriteKeyboardScreenTests`, `PracticeScreenTests` (adds leave mid-session → Continue) pass;
  17 `PracticeStepTests` pass. **Not passing, not from this change:** `HangmanNoteScreenTests` (the dev account has no
  notes on its 235 learning words; the tests need some) and `ReaderPopupTests` (time-zone date bug, see the D85 entry).

### 2026-12-05 — Today's practice: a daily session with a finish line (D85, UX-33)

- Founder: Practice ("235 of 235 left" ×3, rounds) had no sense of accomplishment. Research (2 parallel passes, 2 key
  claims re-checked on the page): docs/daily-session-research.md. Founder decided: 15, a cycle of 3, streak unchanged,
  Keep going = 1 + 1 + 1. Assistant's picks, approved: fill-in first in the cycle, 15-or-what's-available, a light
  checkpoint for Keep going. Not discussed: answers from single exercises count toward the 15.
- Built in `PracticeView.swift`: `DailySession` (count derived from today's answers, nothing stored), a session route
  that reuses the exercise cards and each exercise's claimed rounds (D79), the end screen, the top card; the tiles' "left"
  counts and D66's whole-list bar removed. PRD D85, backlog UX-33, diagrams/flow-daily-session.md.
- Tests: 4 new `PracticeStepTests` (20 pass); new UI test `DailySessionScreenTests` (dev account: 15 cards in cycle order
  to "Done for today", Keep going → exactly 3 → "+3 more done", Finish) and `SwipeBackScreenTests` pass; screenshots in
  /tmp/retain-session checked by eye. **Pre-existing failure, not from this change:** `ReaderPopupTests`
  `displayDate("2026-09-26")` shows "Sep 25, 2026" in a US time zone (a date-only publish date is read as UTC midnight).

### 2026-12-05 — Exercise types research (UX-32)

- Founder asked which exercise types help retention that RetAIn fundamentally lacks, before moving to TestFlight work.
- Two research passes (learning science; 24 products, 5 exams, 2 teaching sources, 35 formats) → docs/exercise-types-research.md:
  gap map on Nation's 18 aspects of knowing a word, evidence per candidate, candidates A–H scored against our rules, open questions.
- Checked at the source: ILH Plus (composition +21.0% vs sentence +11.5% delayed), glossing meta-analysis (multiple-choice
  glosses best), collocation meta-analysis (d = 1.415, N = 3,859), acquisition order (n = 314), second meanings (n = 66).
  Cambridge handbook wording not fetched (PDF over 10 MB): marked unverified.
- Founder's data (read only): fill-in 132/159, hangman 37/44, sentences 37 natural / 12 could be better / 13 wrong of 62;
  the 25 non-natural reasons sorted by hand (one rater): collocation 9, word's grammar pattern 7, meaning 7, other 2.
- Backlog UX-32 added. No code, no decision.

### 2026-12-05 — Jev checks fixes (D83); Hangman wraps long words (D84, UX-30)

- Jev on the 62 fixes of run 29 ($0.0013): at 0.5 it hides 12 of 13 bad fixes, 1 of 40 good (Claude's labels). Founder
  agreed: check every "Try:" fix, hide below 0.5, show it unchecked when Jev is down. `practice.jev_fix`, shared with the
  eval; the call is logged as `fix-jev`. Fresh run 30: 15 of 58 fixes hidden, 0 misses, $0.00010/grade.
- Hangman: words over 12 letters wrap onto even rows of ≤12 (phrases break after a space); `HangmanCard.rows`.
  Screenshots at 375 / 402 pt: 13, 18, 19 letters all on screen.
- Tests: 142 service tests; iOS HangmanTests (incl. new wrap test), FillSentenceTests, WorstCaseScreenshotTests pass.

### 2026-12-05 — Sentence judge chosen; fixes keep the word (TD-20, D82)

- Eval (2026-11-30): 145 sentences × 8 models, $0.13. Founder asked Claude Opus 5.5 to label blind instead of labelling.
  Gemma (production) missed 0 misuses on both answer keys at $0.00010/grade; GLM 5.3 equal at 3.6× the price; DeepSeek,
  Luna miss 1–2; Ling, Nemotron, Solar out. Record: docs/model-bakeoff.md (last section).
- Founder agreed: keep Gemma; add a code check that a fix uses the word (`practice.word_fix`, one retry, else no fix);
  leave 4 grammar-only seeded items (s22–s25) out of scoring. Eval tool can score against a named rater or fixed answers.
- Re-run (run 29): fixes keeping the word 67% → 100%, cost unchanged; 8 of 22 retried fixes weak on a second read (first read said 3). Gemma gave 10 of
  145 different verdicts from one run to the next, so 1–2 item gaps between models are noise.
- Tests: 141 service tests pass (new: `test_a_fix_must_keep_the_word`). Service restarted.

### 2026-11-30 — Long word cards: 5 meanings, then "Show all" (D81, UX-31)

- Founder decided: cards with more than 5 meanings show the first 5 (the server writes examples for 5), then a
  "Show all N meanings" link that expands in place; each opening starts collapsed. Built in `WordCardView.swift`.
- Tests: 12 pass — `WordCardTests` (6, incl. the new rule), `WorstCaseScreenshotTests` (4), new UI test
  `LongCardScreenTests` (dev account's *undercut*: buttons within one swipe; meaning 17 only after Show all) and
  `WatchClipsScreenTests`. Screenshots checked by eye.
- Also today: the founder installed `break-ui`, `apple-design`, `learn-taste` (pinned, MIT, reviewed) in
  `.claude/skills/`; Practice's "due" wording removed; two UI tests updated to D78's labels.
- Founder checked in the simulator: D76 (XP), D78, D79, D80 (GIFs), the "due" wording and
  D81 (tested with *vehicle*, 10 meanings, added then deleted): all good. Pushed.

### 2026-11-30 — Worst-case layout pass with break-ui (UX-30, UX-31)

- Founder asked whether github.com/emilkowalski/skills (20 skills, MIT) fits our UI work. Verdict: mostly web (CSS,
  React, Framer Motion; no SwiftUI in the 11 skills checked); `break-ui` and parts of `apple-design` transfer; the
  reader's web view is the one place the web skills apply directly. Copying 3 skills into `.claude/skills/` was
  blocked by the assistant's safety check (config change); left to the founder.
- Ran `break-ui`'s method by hand on the dev account's test words (n = 270: longest 13 letters, 7 with 11+ meanings,
  168 with two pronunciations; the founder's own account: 35 words, longest 13, none over 5 meanings). New `Tests/WorstCaseScreenshotTests.swift` renders the word card, hangman and the
  fill-in gap at 375/402 pt and 3 text sizes (run: `TEST_RUNNER_SHOTS_DIR=<dir> xcodebuild test … -only-testing:
  RetAInTests/WorstCaseScreenshotTests`; 4 tests pass, 15 PNGs; no assertions yet).
- Confirmed on screenshots: hangman with 19 letters widens the whole card past the screen; the fill-in gap at AX3
  pushes the sentence off the left edge; the "from …" header hyphenates the headword at default size; *undercut*'s
  buttons sit ~4 screens down. Measured: Practice's "Mark retained" (150 pt) fits at default with 2 pt to spare.
  Logged as UX-30 (layout) and UX-31 (long cards, founder's choice). No fixes.

### 2026-11-30 — GIPHY GIFs on the word card: spike, then built for the test period (UX-29, D80)

- Founder idea: two or three GIPHY GIFs at the end of the word card, a funny picture to remember the word by. Logged
  as UX-29 with its trade-offs (abstract words may get wrong-sense GIFs; GIPHY forbids filtering or reordering
  results, storing them or proxying them; "Powered By GIPHY"; the word goes to GIPHY; 100 calls/hour beta key,
  production priced privately; API terms not read: 403 to the assistant).
- Spike `spikes/giphy_fit.py` (founder's API beta key, `GIPHY_API_KEY` in .env.local): top 3 at rating g for the
  founder's 35 saved words; founder labelled each set on a local page. **helps 17 (49%), loose 11 (31%), wrong 5
  (14%), none 2 (6%) → fails** the bar agreed before the run (≥ 60% helps, ≤ 10% wrong). Helps: feelings and visible
  things (jubilant, exuberant, ferocious, opulence, gait); wrong: exigency, impalpable, modicum, posterity, privation;
  no results: obviate, pecuniary. Limits: one labeller, one run, the founder's own words. Labelling page deleted
  (GIPHY's no-storing rule); labels kept in output/giphy-fit-labels.json (gitignored).
- Alternatives discussed after the result: Tenor and stock photos (same keyword miss), mnemonic sites (licences, no API), generated images (checkable, per-word cost, needs an eval). **Founder's call (D80): build GIPHY for the test period** — in context, with the meaning just above, the reader judges; remove before launch if it doesn't earn its place.
- **Built:** `Shared/UI/Giphy.swift` (`Giphy.search` from the phone, ephemeral session = no cache; `GifRow` at the end of `WordCardView` when opened from a surface; `AnimatedGIF` plays with ImageIO's `CGAnimateImageDataWithBlock`, one frame at a time, so the share extension's memory stays small). Key: founder made an iOS API key (`GIPHY_API_KEY`; the spike's key is now `GIPHY_API_KEY_SPIKE`), copied into gitignored `ios/RetAIn/Secrets.xcconfig`, included optionally by the committed `Base.xcconfig` (project.yml `configFiles`), into the app, share and action Info.plists. A first build showed no row: `.task` on an empty `Group` never runs; fixed with a `VStack`. Tests: `GiphyTests` 4 pass; UI `WordGifsScreenTests` passes (row after the buttons, attribution, two frames differ = playing); `WatchClipsScreenTests` still passes; unit suite 93: all pass but TD-24 (known) and 1 skipped. First card in the simulator (*abdicate*) got "Absolute democracy" memes, two in Arabic/Indonesian: the spike's miss, live.

### 2026-11-30 — Each exercise gets its own words (D79)

- **Problem (founder):** all three exercises shared one set of rounds, so exercises 2 and 3 opened on exercise 1's
  five words and were "too easy/almost irrelevant". D72's shuffle hid the order, not the words.
- **Design (agreed in plan mode):** an exercise claims its round when it starts one. Order: words in the set nobody
  has claimed or answered → the next words of the list → words other exercises have had, in priority order. A
  claimed word counts as had even before it's answered (founder: yes). Stored as `rounds: {exercise: n}` on each
  item of the day's set (no new table); claims live on the server because it already picks words and writes
  fill-ins, and they must survive reopening the app.
- **Server:** `practice.claim_round`; `POST /v1/practice/round` takes `exercise` (without it, the old unclaimed
  round, for older app builds). `reschedule`: a won hangman is a clean pass (founder: "same impact on the word as
  other exercises"; it already earns less XP, won ≤ 6 vs 12–15). Tests: 140 pass (5 new, 1 rewritten for the
  hangman rule); flipping the fresh-first order made 3 of them fail, so they test the rule.
- **App:** `PracticeExercise.next` walks only the words its exercise claimed; `more` decides checkpoint vs back to
  the chooser; Next round sends the exercise. iOS unit tests: 89 run, 1 skipped, 1 failure in
  `ReaderPopupTests.testHeaderShowsDekAndSourceLine`: an old test, not touched here; "2026-09-26" shows as Sep 25
  in Pacific time (the date is read as UTC). Practice tests: 16/16 (2 new).
- **Live check (dev account, service restarted, healthy):** one round each → write: ambivalence…aplomb, fill:
  assuage…auspicious, hangman: austere…bemoan; 15 words in the set, none shared. Rounds 0.04–0.05 s; the third
  took 1.7 s because it was asked for before the background write had finished.
- **Trade-off:** the most overdue words get one exercise a day, not three; up to 15 words join the day after one
  round of each, so more fill-in sentences get written (bank first, ~$0.001 each).
- **Docs:** PRD D79 (+ notes on D69, D72); diagrams infra-practice-day, flow-fill-in, flow-hangman,
  flow-use-it-or-explain-it; backlog UX-17, UX-22.
- **Founder to-do:** fresh install from Xcode, then one round of each exercise on the phone.

### 2026-11-25 — "Use it or explain it" (D78)

- **Idea (founder 11-23):** a word → "describe it" exercise. Built first as a fourth card ("What does it mean?"),
  then **merged** with the sentence card on the founder's call (11-25): one card, the word alone, the user uses
  it in a sentence or explains what it means; code tells which. Hints: the meaning, then the note; after a hint
  only a sentence counts ("or explain what it means" struck through, warned under the button).
- **Server:** `POST /v1/practice/write` now takes `answer` + `hint` and routes in code (`practice.answer_kind`:
  uses the word and isn't "X means …" → sentence judge; else → meaning judge, Jev ✓ at 0.9 then Gemma). English
  checked in code (every model accepted Russian in the eval). An explanation moves the word like a sentence. The
  prototype's `/v1/practice/meaning` + `/meaning/hint` are gone. No new table or column.
- **XP:** sentence no hint 15 / 9 / 2 · explanation 10 / 6 / 2 · sentence after a hint 10 / 6 / 2; one answer per
  word per day on this card. **One-time data update** on `data/service.db` (backup `data/service.db.bak-d78`):
  the 70 sentences written before today got `hint` "meaning" (the meaning was on screen), so they score 10, not 12.
- **Eval** `src/evals/meanings.py`, golden `data/evals/golden/meanings.json` (117 answers on 30 words, Claude's
  labels): n = 116 at the judge, 94% accurate, 2% let through, 2% rejected; $0.07 over 7 runs.
  docs/model-bakeoff.md "Meaning judge"; diagrams/eval-meaning-judge.md; flow renamed
  diagrams/flow-use-it-or-explain-it.md.
- **Verified:** 135 Python tests pass; service restarted, live calls on the dev account (explanation after a hint
  refused; "adversity means something good" → wrong; a sentence → judged, +2 XP for wrong). iOS: 87 unit tests,
  all of this work's pass; **one unrelated failure**: ReaderPopupTests `displayDate("2026-09-26")` shows "Sep 25"
  in the Pacific time zone (`PieceHTML.displayDate`, not touched here). Not yet walked through in the simulator.
- **Next:** fresh install from Xcode and try the card; founder labels the eval answers, then `meanings report`.

### 2026-11-25 — `add-to-backlog` skill

- New skill `add-to-backlog` (global since the same day: `~/.claude/skills/`, RetAIn specifics in CLAUDE.md "Backlog"): "add it to the backlog" turns an idea into a user story
  (reader or founder/operator persona; feature / bug / tech-debt / admin templates), checks duplicates and
  dependencies (Depends on / Blocks / Related against backlog items, DEC-n and D-n decisions), requires a real
  trade-off, adds 2–4 Given/When/Then done-when checks, files it at the bottom of an epic, and asks before
  creating a new epic. Borrowed from community skills deanpeters `user-story` and b33eep `user-stories` (INVEST).
  Dependencies go inline in the Implementation cell (a separate column was offered, not chosen).

### 2026-11-22 — XP documented; the phone's stale Tailscale tunnel

- **Phone: "Couldn't load practice"** (wifi icon) after installing the XP build. The server was healthy and answered
  through Funnel, but nothing from the phone (100.104.61.11) had arrived since the restart; the Mac couldn't ping the phone
  and had no handshake with it, though both showed green in Tailscale's admin. Cause: the phone's Tailscale tunnel had gone
  stale (with Tailscale on, the server's name resolves to the Mac's tailnet address). **Fix: Tailscale off and on in its
  app on the phone**; confirmed working. Note: that screen shows the wifi icon for every error, network or not.
- **Docs for XP (D76) and the currency to come:** docs/architecture.md "Points: XP" (how each exercise, the halving,
  reads and the daily bonus are worked out; `/v1/points` and `points` in answer replies; app pieces) and "Later: the
  currency" (append-only `ledger`, signed amounts frozen when written, a unique source key per row, spends as their own
  facts, XP keeps ranking boards, App Store 3.1.1 if sold). New diagram diagrams/infra-points.md. PRD Horizon 3: currency →
  streak saves → leaderboards → friend challenges → unlocks. docs/points-research.md now opens with the outcome and what
  changed from its draft.

### 2026-11-21 — XP built (D76)

- Founder's decisions (logged as D76 on 2026-11-17): XP score only, no currency yet; sentence 12/7/2, fill-in 12 clean /
  7 hint / 5 wrong first try / 3 both, hangman 6 − 1 per wrong letter − 2 for the hint; a read 5 once per piece (share
  sheet counts); 10 for the day's first read or answer (not app open); from the 6th word in an exercise each day, half;
  no comeback bonus, nothing for moving up a box; counter on Practice only; Profile tab replaces Settings; history counts.
- **Server:** `src/service/points.py`: the whole table at the top, scored from `practice_attempts`, `hangman_games` and
  read events when asked; each word scores once per exercise per day on its first try, so a re-sent answer adds nothing
  (the phone-made id on answers is no longer a blocker for XP). `GET /v1/points`; fill / write / hangman replies carry the
  day's points. Service restarted; `/v1/points` answers live.
- **App:** `PointsChip` on Practice's bar (and inside exercises), "+N" for 2 s after an answer, tap → Profile;
  `ProfileView` (XP: today, best day with its date, this week from Monday, all time; streak: current, longest, days
  practised; Settings pushed from it). Bug caught by a screenshot: the best day showed Oct 31 for Nov 1 (a day key read as
  UTC midnight, printed in Pacific): fixed by building and printing it in UTC, with a test in three time zones. TD-24 is
  the same bug in the reader's header.
- Tests: service 117 → 126 pass (`tests/test_points.py`: table, halving, daily bonus once, read once per piece, re-sent
  answer, fill scored only once solved). iOS: `PointsTests` 3 pass; UI `PointsScreenTests`, `AppTourScreenTests` (now
  Profile → Settings), `PracticeScreenTests` pass; the walk-through's day adds up by hand: 10 + 2 + 5×3 + 0 = 27.
  Only TD-24 fails, as before.
- Real data (read-only run): founder's account best day 170 (Oct 31), all-time 1,283; dev account best 96, all-time 483.
- **Next:** founder installs from Xcode and practises; leaderboards (weekly + all-time) once other users exist.

### 2026-11-17 (later) — Points: research (UX-27)

- Founder: points for the day's first open and for each completed exercise, more for fewer errors (all exercise types);
  spending (streak saves, unlocks, monetization) and competing (personal best, weekly leaderboard, friend challenge) later.
- Assistant first explained how the practice list is prioritised (`practice.queue()`: overdue, then never practised,
  then not yet due; rounds of 5; the schedule's boxes). It flagged three concerns from the existing streaks research and the
  code: no product counts merely opening; a big accuracy reward punishes the words the list puts first; one number can't be
  both score and currency.
- Research: three parallel passes (products, evidence, economy and storage). Five sources re-checked at the source
  (Clozemaster formula: the hint halving applies to typed answers only; Duolingo 2024 XP-farming quote; Memrise removing
  points; Deci 1999 effect sizes from the PDF; App Store 3.1.1). Repo claims checked against `db.py` and `app.py`.
  → **docs/points-research.md**.
- Headlines: no product pays for opening the app; when points get farmed, products change what pays (Duolingo re-weighted XP,
  Clozemaster halves early review); rewards that need only engagement do the most harm (d = −0.40) and feedback helps
  (+0.33); wrong attempts help learning, so errors should withhold a bonus, never subtract; score derived on read (D74),
  currency later as an append-only ledger.
- Found in the code: answers have no phone-made id (a retried request would be scored twice); the server would accept a
  second sentence for a word, though the app never offers one (corrected after the founder asked how).
- **Next:** founder reacts to §5 (draft) and answers §6 → PRD D76 → build. No code changed.

### 2026-11-17 (later) — Clip sources explored; no library of our own (D77)

- **YouTube API** (founder's friend's suggestion): the official player can play just the moment a word is said, but the API
  can't find that moment (no caption search; others' captions can't be downloaded), and cutting or downloading is forbidden.
- **YouGlish**: one full YouTube video per result, cued to the word, ⏭ for the next. Not continuous like PlayPhrase's
  pre-cut clips. Its JS widget can auto-advance, but needs their permission for apps.
- **Self-hosting a PlayPhrase-style library**: hardware is cheap (Mac mini + 8–16 TB drive for one user; cloud storage + CDN at
  scale), the law isn't (fair use untested, copy protection, subtitle terms). **Founder: won't go in that direction (D77).**

### 2026-11-17 — See it in action moves onto the word card (D75 amended)

- Founder on the 11-16 build: tapping out to the browser and back for each word isn't the reel they pictured (pre-loaded
  clips scrolling in the app). Assistant: a native clip reel is ordinary iOS work; the blocker is the clip list itself —
  PlayPhrase has no API, taking their video files is scraping their paid product, our own library needs film rights,
  YouTube can't be searched by captions. Options left: a web-view-per-page spike, or asking PlayPhrase for a licence.
- **Founder's call:** drop the Practice card and reel; put **See it in action** on every word card, above the status
  buttons; rename "Got it — mark retained" to **Mark retained** and split it 50/50 with Delete.
- **Built:** full-width secondary button on `WordCardView` (shown wherever the card has status buttons: Words, Practice's
  solved-word sheet, the Reader's sheet incl. inside the share extension — SFSafariViewController runs out of process,
  so the extension's memory budget isn't at risk; not on the capture screen). `watch` events now carry the card's
  surface. Link + browser moved to `Shared/UI/PlayPhrase.swift`; `SeeItInActionView` and its Practice wiring removed.
- **Autoplay spike, scrapped** (branch deleted): our own web view with autoplay allowed still didn't start the clip —
  PlayPhrase's free page never plays it itself; pressing play by script worked on the simulator, but on the phone it was
  slower and glitchier than Apple's browser. Founder: keep Apple's in-app browser; the tap on play stays (PRD H3 note).
- Tests: iOS unit 83 run, only TD-24 fails (`PlayPhraseTests` pass). UI: new `WatchClipsScreenTests` passes (button above
  the row, Mark retained and Delete equal width, PlayPhrase loads "Found 87 phrases" for *abdicate*, Close returns);
  `RetainedWordScreenTests` and `PracticeScreenTests` pass with the new label. Server untouched. Not yet on the phone.

### 2026-11-16 (later) — See it in action: words in film and TV clips (D75)

- Founder floated a Shorts/Reels feed of film and cartoon clips, one word each. Research: PlayPhrase.me (which the
  founder tried with their own words and loved) indexes subtitle lines with timestamps (~2M phrases); its policy
  claims US fair use for ≤8 s clips, names no licence or film source, and offers **no API, free or paid**; a paid
  tier runs through Patreon ($42/yr, founder's screenshot) despite the policy's "voluntary contributions" wording.
  Building our own library = film files + rights we don't have. YouGlish (embed needs permission for apps) gives
  one YouTube video per word; founder prefers PlayPhrase's many titles. **Founder chose link-out.**
- **Built:** Practice card "See it in action" (below the exercises, always available) → `App/SeeItInActionView.swift`:
  a paging reel of learning words (today's practice words first, then the rest A–Z; word, meaning, note) →
  **Watch clips** opens `playphrase.me/#/search?q=<word>&language=en` (founder's link from a real search) in
  SFSafariViewController. Server: `watch` event kind (a look-up like `card`), never shown/streak.
- Tests: service 117 pass (new: watch kept, unknown word rejected, no streak/shown). iOS unit: 84 run, only TD-24
  fails; new `SeeItInActionTests` pass. UI: `SeeItInActionScreenTests` passes (swipe moves to the next word,
  PlayPhrase loads inside the app: "Found 56 phrases" for *affable*, Close returns); `PracticeScreenTests` and
  `SwipeBackScreenTests` still pass. Not yet on the founder's phone.
- Open: PlayPhrase's free tier limits results; their link format can change without notice (one line to update).

### 2026-11-16 — Word stats on the card; hints recorded; practice polish

- **Word card stats list** (built 11-15, extended today): hangman line (games, won, wrong letters avg, hints; time from
  `hangman_games`). Founder questions answered: box = Leitner level 0–4 (gaps 1/3/7/14/30 days; "3 of 4" label is
  misleading, relabel offered); "shown in practice" is 0 for older words because the event only exists from this build
  (adversity: 17 answers on 12 days, 0 shown events; backfill offered, not decided); lapses = box 2+ → 0.
- **Hint events** (founder: "lets do it"): kind `hint`, practice, fill | hangman, `events.detail` = what it showed
  (fill options JSON; hangman `sentence` | `sentence+note`), timed from the tap, answered or not. Card: "Hints asked",
  "Time before hint". Not used by the schedule (later, with FSRS/grading). Assistant's view recorded: collect data that
  can change what the user sees, not everything.
- **Notes in practice:** hangman's Hint shows the note with the word and its forms blanked (any token starting with the
  word's first 6 letters); fill-in shows it under the meaning from the start, blanked until solved, full after (the old
  after-"Correct" note card removed). Button text "Hint" in both (founder caught the mismatch).
- **Sentence field above the keyboard:** SwiftUI only scrolls a focused field until the caret peeks out; the field + Check
  now scroll into view on focus and as the sentence wraps. Missed because screen tests used words without notes.
  `WriteKeyboardScreenTests` checks it with a note.
- **Polished/Try marks:** word-level diff on the phone (`SentenceDiff`, Swift's `difference(from:)`): added → highlighter,
  removed → struck faint red; no marks when under half the sentence is kept. No model step.
- Founder's sentence verdicts so far: 29 (14 natural, 3 with a polish; 9 could-be-better; 6 wrong). The "Try:" for
  *pervasive* swapped in *invasive* (dropped the target word); founder: fine as is, no change.
- **Fill-in's note moved inside the sentence card** ("Your note: …" under the meaning, word blanked until solved): the
  auto-opened keyboard hid the separate note card. Founder: don't backfill "shown in practice" from old answers.
- **Practice exercises are real pushed screens** (system back button + edge swipe; founder asked for swipe-back). Until now an
  exercise swapped in place behind a hand-made "<" (a D57 shortcut, never decided). Word cards were already pushed (swipe
  verified). Fill-in's auto-keyboard broke on the pushed screen (focus asked mid-slide is dropped): it now asks until
  it holds (≤ 1.5 s). Tests: `SwipeBackScreenTests` (exercise, word card, keyboard on arrival); walk-through passes.
- In-card fill-in note is handwritten (the app-wide rounded design was replacing the font).
- Tests: service 116 pass; iOS unit all pass but TD-24 (date); new UI tests `HangmanNoteScreenTests`,
  `WriteKeyboardScreenTests` pass. Not yet on the founder's phone.

### 2026-11-15 — Streaks and stats: data model built (D74)

- Founder decided D74: daily streak on read or practice (not app opens, not saves); no protection until points
  buy a save; a never-resetting total of days; "shown" only in reader and practice. Rejected "due" framing:
  practice is one prioritised list (D66) — saved as a standing memory.
- Best-practice review before building (founder asked): three fixes folded in — all phone-reported behaviour in
  one `events` table, stored raw with counting rules applied on read, and each answer saved in one transaction
  with its schedule change. Filed TD-26 (account deletion + foreign keys) and TD-27 (duplicate answers on retry).
- Server: `src/service/stats.py`; `practice_attempts` gains box before/after, due after, sentence id, seconds;
  new `word_log`; `events` rebuilt (88 taps kept, 63 matched to a word); 279 words backfilled with "added";
  `POST /v1/events`, `GET /v1/stats`, `GET /v1/words/{id}/stats`. Live DB backed up first
  (data/service.db.bak-2026-11-15). Tests: 113 pass (8 new). Service restarted, healthy.
- App: `EventQueue` (one file per event in the app group, after Apple TN2408), reader visibility script and 10 s
  read, practice shown + answer seconds, taps through the queue. iOS unit tests: the 7 new ones pass; one old
  failure is TD-24's date bug (not rerun on old code).
- Not verified yet: on device (needs a fresh install from Xcode).

### 2026-11-13 — Streaks and stats: research (UX-25)

- Founder: time for streaks, daily progress and stats (user, word, exercise); data model first, UX later.
  PRD's "no streaks or daily goal" line was outdated → marked superseded. Founder's rules: a day counts on
  practice or opening the app; "shown" only when the user actually saw it; full research before design.
- Research (three parallel passes, checked against the repo) → docs/streaks-stats-research.md. Headlines:
  no competitor counts just opening the app; streaks raise engagement, their effect on learning is barely
  measured (one weak RCT, weekly streaks); broken streaks drive quitting, and allowed skips / repair /
  rewarding the comeback soften it; streaks must not push review-ahead.
- Data gaps found: no box before/after on answers, status changes unlogged, no app-open or seen facts,
  taps stamped with arrival day (app.py:414), no account deletion or enforced foreign keys.
- Also: the Mac's disk filled up mid-session (3.5 GB free when it came back); service healthy.

### 2026-11-11 — Fill-in sentences rotate through settings (D73)

- Founder: the same *temerity* sentence on several days. Diagnosis: the bank (D60) never repeated a sentence (ids 49, 62,
  74, 103, 137, 157, each answered once), but the writer got identical input and wrote near-copies (temerity 5/6 "young
  intern…board meeting"; acumen 5/5 "Her sharp business acumen allowed her to navigate…"). Founder: no bank sentences in
  the prompt; rotate 20+ topics.
- Built: `prompts/exercises/fill-topics.md` (24), `practice.topics_for` / `fill_message`, prompt rule, `practice_sentences.topic`
  (+ migration); eval `fill variety` and `--prompt` / `--no-settings` on `fill run`.
- Eval (runs 5–11, blind, Claude Code): one forced setting hurt (Flash-Lite good 45 → 39/51, 4 bad past Jev); three offered,
  model picks → Gemma good 47 → 47/51, openings per word 3.6 → 4.5 of 5. Founder approved three offered.
- OpenRouter: the eval's Gemma runs hit 401 (known since 11-01, left then). Founder replaced the key mid-session; restarted
  the service on the committed code first so the new key went live before D73 was approved, then again with D73. TD-25 (alert).
- Tests: service 105/105 (1 new: a word's sentences get the next settings, no repeats in 3 sentences).

### 2026-11-02 — Each exercise shuffles its round (D72)

- Founder: hangman's words should be randomized — after two exercises you remember the sequence. Agreed: shuffle inside
  each round of 5, per exercise, fixed for the day (FNV-1a of day|exercise|word); rounds stay in priority order. All
  three exercises (fill-in after sentences leaked the same way). Extras (bigger hangman pool, fresh words first): declined.
- Built: `PracticeExercise.next(_:day:)` in `App/PracticeView.swift`; the four callers pass the set's day.
- Tests: PracticeStepTests 13/13 (1 new: own order per exercise, rounds in order, stable on reopen); practice
  walk-through passes against the live service.

### 2026-11-01 (night) — Words: show, sort, Learn again (D71)

- Founder (before bed): filter by status, sort A–Z / newest / oldest, resurrect a retained word. Agreed: one standard
  iOS menu behind a filter icon (founder's call), All by default, "Learning" kept, a returning word starts over.
- Server: `PATCH /v1/words` retained → learning resets box 0 / due NULL (note and date kept); saving a retained word
  again does the same. App: `WordsShow` / `WordsSort` (@AppStorage), `WordsView.groups(_:show:sort:)`, the toolbar
  menu (sections with ticks; icon fills when not default), "Learn again" on the card, swipe renamed "Learn again".
- Found while testing: menu Pickers hid their section titles → plain buttons with ticks; chunky buttons sized to
  their label were clipped → 16 pt side padding. The dev account's words share one saved timestamp, so "Newest"
  looks like reverse A–Z there; the founder's account has real dates (newest: precarious, exuberant, auspicious).
- Tests: service 104/104 (1 new); iOS WordSearchTests 9/9 (1 new); new UI test `RetainedWordScreenTests` (retain →
  filter → Learn again → sort) passes. The full run showed `DeleteWordScreenTests` flaky (scrolling a 235-word A–Z list
  left the row under the search bar; the tour test also tapped the section header instead of the first word) →
  both fixed; the delete test now goes through search and clears leftovers (3/3 passes, 25 s instead of 1–3 min).
  Full iOS run: 71 — 68 pass, 1 skipped, TD-24, and the delete test before its fix.

### 2026-11-01 — The notebook look on every screen (D70)

- Founder: continue with all screens and sheets. Done: Words (native list on paper, cream rows, chunky Add), the word
  card (ink status chip, handwritten lined note card + note editor, chunky Save/Cancel/Retained/Delete, badges on
  highlighter), My Reads, the reader page background (tier colours untouched), Settings, sign-in (handwritten
  "RetAIn"), the share/Safari sheet; Caveat bundled in both extensions; `notebookList`, `chip`, a `destructive` button.
- Bugs found in screenshots and fixed: the handwriting font wasn't found by name (`Font.custom("Caveat")` fell back
  to the system font) → loaded by family via UIFont, scaled with Dynamic Type; the app-wide rounded design then
  replaced it → `.fontDesign(nil)` on note cards; ruled lines now follow the font's real line height.
  A project.yml edit briefly broke the Safari action's name ("RetAInize"); caught in the diff and restored.
- Tests (dark run): 69 — 66 pass, 1 skipped, TD-24, and the reader highlight-colour test, which only passes in light
  appearance (re-run in light: passes) → noted in UX-23. UI walk-throughs (Practice, notes, search, delete, new
  `AppTourScreenTests`) pass; screenshots sent to the founder.

### 2026-11-01 — The notebook look (D70), Practice first

- Founder wanted the app's own look on native components ("bubbly … like Duolingo"). Mocked 3 directions, then two
  A-based ones (notebook, old newspaper), then the notebook on other screens with and without ruled lines, on a
  claude.ai canvas ("RetAIn style directions"). Picked: A × notebook, ruled lines only on note cards, SF Pro Rounded,
  Caveat handwriting; ink blue replaces teal.
- Built: `Shared/UI/Brand.swift` (light/dark colour pairs, `ChunkyButtonStyle`, `paperCard`, `noteCard`,
  `InkProgress`), `App/Theme.swift` (`Font.hand`, handwritten large titles), Caveat in `App/Fonts` (+ OFL text,
  registered in project.yml); root: `.fontDesign(.rounded)` + ink tint; Practice, fill-in, write, hangman restyled.
- Two bugs caught in screenshots and fixed: the app-wide rounded design overrode the serif sentences (now pinned
  `.fontDesign(.serif)`); hangman's correct keys had cream letters on yellow in dark mode (now always dark).
- Tests: walk-through passes in light and dark (screens sent to the founder); app builds after the last fix.

### 2026-11-01 — Hangman (D69)

- Founder decisions: every word eligible (no minimum length); clue = meaning, hint = the banked fill-in sentence;
  exercises independent (no skipping); the stardust look; per-game stats for later leaderboards. Assistant's picks,
  approved: 6 fixed lives; game on the phone with the log re-checked on the server; lost = miss, won = no promotion.
- Built: `App/HangmanView.swift` (`HangmanGame` rules + `HangmanCard`), the shared `Stardust` tiles gained a mist
  level and per-cell masks; server `hangman_result` / `play_hangman`, `POST /v1/practice/hangman` (one game per
  word a day), table `hangman_games`; `reschedule` counts a lost game as a miss and never promotes on a win alone.
- Tests: service 103/103 (2 new); iOS HangmanTests 3/3; full iOS run 65 (62 pass, 1 skipped, the hangman test
  fixed after the run, known TD-24); walk-through passes with a hangman step (game stored: 11 guesses, lost).
- Seen in passing: the dev account's *abdicate* has no fill-in sentence today (so no hint) — another word the
  sentence checks rejected; same open question as *untarnishable* (Jev's scores).

### 2026-11-01 — Words tab sorted A–Z

- Founder: sort the words alphabetically. Each group of the Words tab (learning, then retained) is now A–Z, ignoring
  case and accents (`WordsView.groups`); search results keep their relevance ranking (D63); the server's order is
  unchanged (nothing needed it; the widget sorts its own copy). Test: `testListIsAlphabeticalWithinEachGroup` (WordSearchTests 8/8).

### 2026-11-01 — Meaning vs grammar in the sentence judge (D68)

- Founder on *exigency* ("could be better" for a missing "the"): grammar shouldn't count; say the meaning is right and
  show a polished sentence. Line agreed: the word's own prepositions/objects are usage, everything else is grammar.
- Tried "ignore grammar" in the prompt: no effect (1 of 5 grammar-only items passed). Polish-first (the judge writes
  the grammar-fixed sentence, then judges it) worked: 5/5. Founder asked for a bigger test: a 100-sentence stress set
  (Claude-written, own file) → production judge passed 17/35 grammar-only sentences, the new one 35/35; 0 of 40 wrong
  sentences let through by either. One known gap: the polish step can drop a wrong preposition ("placated at").
- Built: prompt v3 (`f84c962e6f`), `practice.shown_fix` (natural → "Polished:" sentence, else "Try:"; same stored
  field), app card "✓ Meaning correct" + "Polished:"; eval `--set` / `--prompt` options + stress set. Spend $0.20.
- Tests: service 101/101 (1 new); app builds; practice walk-through passes ("Meaning correct" on a Jev-passed
  sentence). Service restarted.

### 2026-11-01 — Sentence judge v2 (D67)

- Founder's *uncouth* sentence was called wrong although the card said "Clumsy, awkward."; the "Try" swapped the
  word out. Root cause: the card shows Wiktionary's first meaning; the judge got only that one meaning and judged by
  modern usage; the fix rule ("keep the writer's meaning") pushed it to drop the word.
- Founder's rule: any meaning counts; judge only the word; always give the reason, the user may disagree.
- Built: the judge gets every card meaning (`practice.meanings` + `judge_message`, shared with the eval); prompt v2.
  Eval: 15 new golden items (provisional), new "fix keeps the word" metric; 4 Flash-Lite runs, $0.11 (record:
  docs/model-bakeoff.md "Sentence judge v2"). Shipped v2 as measured (prompt 7c6e6037b4); a "name the meaning
  first" variant didn't help. *Uncouth* stays wrong with a clear reason — the card's meaning wording is the issue.
- Found: OpenRouter key returns 401 since ~Oct 27; production Gemma calls all fall back to Flash-Lite (165 calls
  Oct 29 – Nov 1, none on Gemma; ~3× the cost per judgement). Founder: leave for now.
- Tests: service 100/100 (1 new: the judge sees every meaning). Service restarted.

### 2026-10-31 — One list, no limit (D66)

- Founder on the phone: only 12 of 25+ words today. Data: 12 in today's set (due + new), 13 not due (Nov 1–12)
  in review ahead, which D60 locked until today's set was done — and it never could be: *untarnishable* had no
  fill-in sentence (the fill card said Done; the word was untouched). Founder: no such thing as "due today",
  one list, prioritise within it, never limit. The lock was my D60 pick; removed.
- Server: `queue()` returns every learning word (due → new → not due), each tagged `part` for the schedule rule
  (early correct answers still don't promote); `add_round` takes the next 5, no part; `/round` ignores `part`
  (old builds still work, `remaining` keeps its shape). `refill()`: a word without a fill-in gets one background
  retry per day. App: one chooser ("N of M practised today · due words come first"), no review-ahead section,
  words without a fill-in named.
- Evidence for the open Jev question: 12 Gemma sentences for *untarnishable* / *uncouth* on 10-30/31, all fine
  to read, none kept; the call log doesn't tie Jev's score to its sentence, so the cause is inferred.
- Tests: service 99/99 (practice 26: 2 new, 5 updated); iOS 61: 59 pass, 1 skipped, known TD-24; walk-through passes
  (dev account: "10 of 235 words practised today", no gate). Service restarted.

### 2026-10-30 — Stardust fill-in gap (D65)

- Founder saw a fill-in with no gap on the phone ("…increasingly / as the storm…"). The server data was right
  (`_____` in the sentence); the app drew the blank as eight underlined spaces, and iOS hides spaces at a line end.
- Founder's mockup: letter boxes that fill as you type, wrong letters bouncing. Agreed after pushback: no letter-by-
  letter rejection (it would turn recall into Hangman and remove the miss signal); judged on Check only. Founder
  asked for mist/stardust instead of boxes; built stardust per letter (assistant's pick). Hangman → UX-22 / Horizon 3.
- Built: `App/FillSentence.swift` — a wrapping `FlowLayout` (words + the gap share a baseline), the letter gap, and
  `Stardust` (one Canvas, seeded particles, still under Reduce Motion); shake via keyframeAnimator + haptics. The gap
  is the input (hidden field, focused on arrival); the "Type the word" box is gone. Server: `fill.letters` (length
  only; the word stays hidden until solved). Service restarted.
- Tests: service practice 24/24; iOS 60: 58 pass, 1 skipped, 1 known TD-24 failure; new `FillSentenceTests` renders
  the "precarious" sentence at 4 widths × 4 states (gap at line end, mid-line, line start: all visible); practice UI
  walk-through passes (typing, wrong, solved screenshots). Not yet on the phone; the animation's feel is a device call.
- 2026-10-31, founder feedback on screenshots: dust didn't read as an input; solved word underlined; wanted it tappable.
  Now: text-high teal tiles + dust + blinking caret, keyboard back after a wrong try; solved word bold teal, tap →
  word card sheet (as the reader). Brand colour `Color.brand` (`Shared/UI/Brand.swift`, #0D9488 light / #2DD4BF dark).
  Render test + walk-through (now opens the card) pass.

### 2026-10-30 — RetAInize tab removed (D64)

- Founder: drop the copy-paste tab; users RetAInize inside the other app. Removed `TransformView.swift`; app opens
  on Practice (four tabs). Dependency found and fixed: the paused Reddit/Facebook message (D52) pointed at the paste
  tab — now "Select the post's text, then share the selection to RetAIn". My Reads empty text updated; the test
  sample article moved into `RetAInClientTests`.
- Founder's question answered from data: 24 learning words, today's set 16 = 15 never practised + 1 due (temerity);
  8 not due yet (Nov 1 / 4 / 12) wait in review ahead. Working as designed (D60).
- Tests: iOS unit 55/57 + 1 skipped + known TD-24; simulator launch screenshot shows the four tabs.

### 2026-10-30 — Word search (D63)

- Founder: a word search following keyword-search best practice. Built on the phone over the loaded list
  (no server change): case/accent/space-insensitive; every term must match; fields = word, meanings, note;
  ranking exact → prefix → inflection → contains → note → meaning → near-misspelling; bold matches; the second
  line shows the matching note or meaning; "Add “…”" from search, below results, hidden for saved words or forms.
- Two fixes after the simulator walk-through: Add row moved below results (it sat above "acrimony" for the typo
  "acrimonie"); inflection matching limited to real endings (gazette ≠ gaze) and Add hidden for forms (bolstered).
- Tests: iOS unit 55/57 + 1 skipped + known TD-24 (7 new search tests); UI walk-through passes (bolstered, bitter,
  acrimonie, zzqx). Not yet on the phone.

### 2026-10-29 — Delete replaces Archive (D62)

- Founder: users delete words instead of archiving; deleted words aren't visible; soft delete is fine. Agreed:
  Delete replaces Archive entirely; a deleted word saved again starts fresh (no note, new schedule).
- Server: `status='deleted'` (chosen over a `deleted_at` column: everything else already filters on learning),
  `DELETE /v1/words/{id}`, list hides deleted, PATCH can't touch them, re-save resets note/box/due/added/day,
  today's practice drops a deleted word, "archived" → deleted at startup and from old app builds. Founder's
  account: agelast, походка, obscolesence, obsolesence, impervias → deleted (verified); 25 learning, 1 retained.
- App: red Delete swipe (list), Delete button on the card; Archive gone; list shows learning + retained only.
- Tests: service 97/97 (5 new + 1 practice); iOS unit 48/50 + 1 skipped + known TD-24; UI walk-through passes
  (add → swipe delete → gone → add again → delete from card). Dev account: "perspicacious" left deleted by the test.

### 2026-10-29 — Rarity on every word card (D61)

- Founder: a "rarity coefficient" so a super-rare find (agelast) can be archived. Agreed after pushback: frequency
  data, not a model; bands, not a raw 0–1 number. New dependency approved: wordfreq 3.1.1 (docs read: Apache-2.0
  code, CC BY-SA 4.0 data, frozen ~2021; works on Python 3.14).
- Measured on 265 saved words before building: founder 30 → Common 1 · Advanced 8 · Uncommon 11 · Rare 4 · Very
  rare 2 (+4 typos, unverified); dev 235 → 1 · 139 · 94 · 1 · 0. Wiktionary rare tags rejected (flagged "fraught").
- Built: `src/service/rarity.py`, `dictionary.inflections` (suffix rules confirmed by Wiktionary's form-of links),
  `lexicon.zipf` scored on card creation and at service start (all 257 live cards scored), card `rarity {zipf, band}`;
  app: dots + band + "about once every N books" on the card, dots on the list row, wordfreq credit.
- Tests: service 92/92 (5 new); iOS unit 48/50 + 1 skipped + the known TD-24 failure; simulator screenshots of the
  card and list. Not yet on the phone. Fill-in keyboard issue on the phone: not reproducible in the simulator with the
  on-screen keyboard (probe 2026-10-29); founder to check a connected Bluetooth keyboard / other fields.

### 2026-10-28 — Practice without a cap: today's set, review ahead, sentence bank (D60)

- Founder: always model-written fill-ins; no 5-a-day cap but prioritised by spaced repetition; reuse unseen sentences
  so each word shows up in varied sentences with fewer model calls; the list separates "today's set" from "review
  ahead". Pushback agreed: review ahead must not promote a word (early recall is easy recall); a miss still counts.
  Founder accepted the new-word snowball risk (no new-word limit). Gamification deferred.
- Evidence used: founder's fill-ins Oct 5–16 (n = 30): 10 from reads (repeat the newest), 19 model, 1 none.
  Cost per model sentence ~$0.00006 (n = 60 calls), so the bank is mainly about speed.
- Service: `practice.queue` (today: due → new; ahead: soonest first), `add_round` (5 words) + background `warm`
  for the round after, `POST /v1/practice/round {part}`, `remaining` counts on the set, `part` on items;
  `from_reads` and the 3-per-word cap removed; new table `sentence_views` (answered = seen); review-ahead rule in
  `reschedule`.
- App: chooser with TODAY'S SET (words practised / total + bar) and REVIEW AHEAD (after today's set is done);
  round checkpoint; "Review ahead" label on cards; "From one of your reads" label removed.
- Tests: service 87/87 (7 new, 1 removed with `from_reads`); iOS unit 47/49 + 1 skipped + the known TD-24 date
  failure; UI walk-through passes through a checkpoint into round two. Live dev account: round one 1.3 s, round two
  0.05 s. Not yet seen on screen: review ahead (the dev account has 225 words left in today's set).
- Founder asked why 235 words: those are the dev account's seeded words (simulator/tests). His account has 30 words,
  all captured in the app (25 learning, 1 retained, 4 archived).

### 2026-10-26 — The user's note on a saved word (D59)

- Founder asked for a free-text note per saved word (a translation, an example that resonates; "the note is
  important"). Plan approved with the assistant's picks: note added after saving, shown in practice, not in the widget.
- Service: `words.note` column (startup migration); `PATCH /v1/words/{id}` takes `status` and/or `note` (≤ 1,000 chars,
  blank clears, a note-only edit leaves the status alone); re-saving a word keeps its note; the practice set reads the
  note live, so an edit shows the same day.
- App: "Your note" block first under the word on the card, editable in the word list, the capture screen and the reader
  sheet; note icon on the list row; on the sentence card, and on the fill-in only once solved.
- Privacy: the note reaches no model. The rewrite engine keeps only word → definition (generate.py:708); a new test spies
  on every practice prompt (fill writer, lookalikes, hint, Jev, judge) and finds no note.
- Tests: service 81/81 (4 new); iOS unit 45/46 + 1 skipped — the one failure is an existing date bug in the reader header,
  unrelated (TD-24); new UI test adds, shows and clears a note (screenshots in /tmp/retain-notes/).
  Not yet seen: the note in practice on screen, the capture-screen and reader-sheet editors — check on the phone.

### 2026-10-07 — Founder's account trimmed to his own captures

- Founder asked to keep only the words he captured in the app. The `words` table has no origin column; `added`
  separated them: 41 bare-date rows (words.json seed), 193 added 2026-09-26 21:50–21:54 UTC (Claude-recommended,
  founder-filtered bulk insert), 15 app captures. Two rules (keep list; timestamp) agreed on the same 234 rows.
- Deleted in one checked transaction: 234 words, their 3 practice attempts (galvanize ×2, squander), and today's
  practice set (4 of 5 items were removed words; rebuilds on next open). Dev account (235), words.json, shared word
  cards and piece history untouched. Account now 15 words.
- Backup: `data/service.db.bak-2026-10-07` (new gitignore rule `data/service.db.bak-*`).
- Proposed, not built: a `words.source` column (seed | suggested | captured) so origin no longer rests on timestamps.

### 2026-10-07 — Fill-in retries (founder feedback from the phone)

- A wrong answer (typed or pill) no longer reveals the word: it goes into the blank in red, tappable for its own
  dictionary meaning; the user tries until right; tried pills are struck out. Every try is a row; the schedule reads
  the first try (founder agreed: wrong first → tomorrow); a Hint is not a try. Any inflection of the word counts.
- Tests: service 77/77 (3 new); iOS practice 8/8; UI walk-through passes (wrong pill, wrong typed guess, finish).
  Not yet seen: the meaning popover on tap (dev account's fill-ins were used up) — check on the phone.

### 2026-10-06 — D58 step (c): the fill-in Hint, built

- Founder picked DeepSeek for lookalikes and the Jev check on Hint tap. Lookalikes are written in the daily prep
  only for lemmas without them (table `lookalikes`, shared); Hint (`POST /v1/practice/hint`) has Jev drop any that
  read naturally in the user's blank (P ≥ 0.5) and keeps the options on today's set (asking again is free).
  A pill submits like typing; the attempt stores the options shown (`practice_attempts.hint`).
- Live on the dev account: 5 lemmas prepared (DeepSeek ~0.75 s, $0.0002 each), Hint 0.15–0.20 s
  (e.g. acumen → album, cumin, acorn). Simulator walk-through passes with a pill tap.
- Bug found and fixed: parallel prep copied other threads' rows from the shared call log, so practice costs were
  recorded several times over (fill sentences and the judge had the same pattern). Each call now hands back its own
  row (`G.last_call()`); regression test added. The engine's version is TD in the backlog.
- Tests: service 75/75; iOS practice 7/7; UI walk-through passes.

### 2026-10-06 — D58 steps (a) lookalike eval and (b) lemma on save

- (a) Lookalike writer eval: 5 models on the 51 golden words, 394 lookalikes graded blind (Claude Code), Jev
  scored in the blank (docs/model-bakeoff.md "Lookalike writer"). Ask for 5, code keeps 3 (real word, same part of
  speech, not a form of the target, spelling similarity ≥ 0.4 — founder relaxed the best-fit 0.45). Jev ≥ 0.5
  in the blank catches 16/18 lookalikes that fit. Recommendation pending founder: DeepSeek v4.1 Flash writes
  them, Jev checks on Hint tap.
- (b) A saved word is stored as its lemma when Wiktionary marks it an inflection ("form of": propensities →
  propensity, mice → mouse); spelling variants stay (belabor). Words with their own adjective sense stay too
  (protracted, scathing — and "bolstered", listed as an adjective meaning "padded"). 0 of 244 saved words change.

### 2026-10-05 — Full record of every judged sentence

- Founder asked for everything about a sentence judgment to be saved; agreed after weighing it (tuning data,
  real eval material, explaining verdicts vs. privacy of users' writing → AD-11 before anyone else installs).
- `practice_attempts` gains `p_natural` and `judged_by` (jev | llm); `calls` gains `attempt_id`; Jev's call row now
  keeps all three probabilities in `response` and a hash of its question wording in `prompt_sha`. Full prompts are
  not copied per call (the hash identifies the version).
- Tests 68/68 (1 new). Live check on the dev account (1 sentence, ~$0.0001): attempt 18 stored Jev
  {wrong 0.75, could-be-better 0.24, natural 0.01} and Gemma's raw reply, both linked. Older attempts (≤ 17) have
  no score or link: that data was never kept.

### 2026-10-05 — Practice: chooser, any order (D57)

- Founder testing on the phone asked where the fill-in sentence comes from: own reads first (newest piece where the
  word was highlighted), else a cached Gemma sentence that Jev passed at ≥ 0.9. In the dev account's 2 sets (n = 10
  exercises), 4 came from reads.
- Founder: the user picks where to start; neither exercise is mandatory. Built: the Practice tab opens on a chooser
  (two cards with "n of 5 left", today's words and Mark retained below); a back button leaves an exercise at any point.
- Schedule rewritten (`reschedule`): any miss → tomorrow; "could be better" → same gap; otherwise +1 gap from the box
  at set-build time, so either exercise alone moves a word and both clean count once. Tradeoff (fill-only users climb
  without ever writing) recorded in D57.
- Tests: service 67/67 (2 new schedule tests); iOS practice unit tests rewritten (5) and pass; UI walk-through passes
  (sentence first, leave, fill-ins, back to the chooser). Unrelated failure seen: ReaderPopupTests date off by a day
  (`testHeaderShowsDekAndSourceLine`), not touched here.

### 2026-10-04 — Jev PoC steps 1–2, rule D55, daily practice built (D56)

- Jev word checker: AUC 0.90 but probabilities sit high; at its best cut it rejects 8% of good words vs Gemma's 1% → Gemma
  stays (founder). Jev sentence judge: too lenient alone (softens 43% of wrong sentences), but as a gate (✓ only at
  P(natural) ≥ 0.9) 0/35 wrong passed → founder: Jev is the first-tier decider.
- Founder rule **D55**: anywhere a model does anything, there's an eval. Built two: sentence-feedback writer (218 entries graded
  blind; 4 models tie at 67–73%, shared failure = fixes that change meaning; Gemma on cost) and fill-in sentence writer (95
  graded; 94/95 natural, ~3/4 blanks admit a synonym → UI shows the meaning as the cue). deepseek dropped as default.
- Founder delegated the exercise design ("I will react on UI"). Built **UX-16 / D56**: `src/service/practice.py`,
  `src/service/typesafe.py` (one Jev caller shared with the evals), routes /v1/practice/{today,fill,write}, tables
  practice_sets / practice_attempts / practice_sentences, words.box + due_day; iOS `PracticeView`, `PracticeReminder`,
  Settings toggle. Live check (dev user): set in 1.6 s, Jev ✓ 0.15 s / $0.00002, Gemma verdict 3.2 s / $0.00013, schedule moves
  as designed. Tests: service 65 pass (8 new); iOS 41/42 (the 1 = known TD-15 date bug); UI walk-through passes — it caught
  an error message hidden under the keyboard (fixed: Check closes the keyboard).
- Open: feedback prompt v2 (keep the writer's meaning) through the eval first; definitions on cards are Wiktionary's first
  sense, sometimes the literal one (e.g. linchpin's axle pin) — shows as the fill-in cue too.

### 2026-10-04 — Jev research, D54, diagrams per flow and per eval

- Founder: cost is decisive (P2 open; 10K free users) — corrected Claude's lean toward gemini-3.8-flash (~$3,700/mo at 10K users
  × 5 grades/day vs ~$120 for deepseek-v4.1-flash). Founder: users can't argue with a verdict, so pushback doesn't count.
- Read TypeSafe's Jev docs (~20 of 60+ pages): typed answers only (choice / score / yes-no) with probabilities, $0.042 per
  million input tokens, output free, ~100 ms; no text; weak spots: literal reading, option-order bias, large irrelevant input;
  zero retention is enterprise-only. Logged **D54**: every yes/no, choice or score step is tested against Jev.
- Diagrams reorganised at the founder's request: `flow-` per user interaction (share an article, save a word, fill in the
  word, write a sentence), `eval-` per eval (article rewrite, word checker, sentence judge), `infra-` (model fallback, user
  day). Live model steps are separated from evals: checkers run live as quality gates; evals run only while building.
- Founder listed the five Jev steps; plan recorded (TD-21, docs/model-bakeoff.md "Jev PoC"). Jev is not used as the grader.
- Fixed a date-dependent test (`test_day_never_moves_back` failed on any day after 2026-10-01). 54 tests pass.

### 2026-10-01 — Sentence-judge eval run (TD-20)

- Founder asked why he should write and label instead of Claude; told: real learner sentences can't be faked (seeded
  errors were too easy), and an AI answer key makes the test circular. Founder: "do it yourself for now."
- Added 30 synthetic learner sentences (origin `synthetic`, 14 natural / 9 could-be-better / 7 wrong) and treated
  Claude's borderline labels as provisional gold; any founder label overrides. The report counts provisional answers.
- Registered gemini-3.8-flash and deepseek-v4-pro (OpenRouter list price). Ran 6 models on 120 items: results table
  in docs/model-bakeoff.md. Every model caught all 35 wrong items; deepseek-v4.1-flash fewest false alarms (1) and no
  pushback flips; pricier models no better. 16 items where most models disagree with the key, several looking like
  Claude's labels were too lenient — human review of those 16 is the next step. Tests: 54 pass.

### 2026-10-01 — Sentence-judge eval harness (TD-20)

- Founder asked what the test set is for: an eval, i.e. known answers to score a judge model against (which model,
  which prompt, regressions later). Answer key: published sentences (natural), deliberately broken ones (wrong),
  borderline ones (founder's label), founder-written ones (an independent rater's label).
- Built `src/evals/sentences.py` + `prompts/exercises/sentence-judge.md` (outside `prompts/*.md` so the rewrite
  evals' engine fingerprint doesn't change). Golden set `data/evals/golden/sentences.json`: 35 native quotations
  (from the raw Wiktionary dump), 28 seeded errors (collocation / connotation / wrong sense / word form), 27
  borderline (register slips moved here from seeded: they're rarely flatly wrong). Append-only.
- Scores: missed (wrong called natural), false alarms, nitpicks, could-be agreement, kappa, fix size, pushback flips
  (20-item subset gets an arguing second turn), $/grade, p50. Shown in `src/evals report`.
- First runs (63 items with known answers): Gemma 0/28 missed, 9% false alarms, 11% flips; gpt-6-luna 1/28 missed,
  9% false alarms, 7% flips (caved on "adamant on"). Seeded errors are too easy; some "native" flags look right
  ("assuage conflicts", "misgivings proved prudent"). Under 2 cents total. Tests: 12 evals, 54 overall, all pass.

### 2026-09-30 — Exercises direction + competitive scan (D53)

- Founder: 250 words is too many to meet "in the wild"; 10–20 at a time feels right. Checked the
  service DB: **34 pieces** offered the ~235-word menu → 86 placements, 53 distinct words, 182 (77%)
  never placed, max 4 placements for any word (*linchpin, protracted, deft, extrapolate*).
- Founder rejected capping the list (users add as many as they like; they mark retained in MVP)
  and proposed in-app exercises instead of more work on the transform. Assistant's cautions on record: exercises are the
  crowded part of the market (Anki, Quizlet, Duolingo, ChatGPT for free); a daily feed faces the
  PoC 1 habit problem; image generation fits poorly (the list is abstract words); AI chat as a paid
  tier is weak — what's worth paying for is the user's state (words, misses, schedule).
- Agreed: two types — fill in the word + write your own sentence (a model judges collocation,
  register, connotation); code schedules, the model builds and judges. Logged as **D53**
  (supersedes D34's no-scheduler rule for exercises only).
- Competitive scan (three research agents, web only, no app installed) → docs/poc2-transform.md §10.
  Closest: ReadUnbound (own list + AI-graded sentences + spaced review + reading, few ratings),
  VORCA (fixed list, schools). No one places a user's English words into their own reading.
  Research: three fill-ins beat one sentence (Folse 2006), so both types stay; LLM judges are
  precise but miss errors; no naturalness benchmark exists → TD-20 eval comes first.
- Backlog: TD-20 (sentence-judge eval), UX-16 (daily exercises). PRD §6 scan item closed.

### 2026-09-30 — Reddit and Facebook link reading paused (D52)

- Founder asked what AD-10 means and what shipping as is would risk: rejection under Apple 5.2.2
  is the mild case; worse is removal after launch or a legal letter to an individual seller (D39).
  Decision: pause the two readers that load pages in a hidden web view (Reddit, Facebook); keep X.
- Built `Shared/Sharing/Readers/PausedReader.swift`: wraps a reader, keeps claiming its links (so
  they don't fall through to the generic web-page reader) and answers "Copy the text instead".
  `ShareRouter` wraps `RedditReader` and `FacebookReader`; the readers and their tests are unchanged.
  Still works: text shared from those apps, and the Safari action on their pages.
- SharingTests: 17 run, 0 failures, 1 skipped (live X probe, opt-in). **Founder confirmed on the phone (2026-09-30).**

### 2026-09-30 — Siri verified on device; backlog housekeeping

- Founder confirmed Siri capture (UX-15) works end to end on the phone.
- Backlog cleaned up (docs only): TD-18 marked as a duplicate of TD-15 (same date bug), UX-12
  folded into UX-3 (founder rule: no start without words, at least 20), and the decisions range
  corrected to D1–D50. This file's start-here note now says DEC-1..4 (there was never a DEC-5).
- **TD-17 fixed:** the daily cap and "spent today" now count local days (midnight to midnight,
  `RETAIN_TZ`, default America/Los_Angeles). Before, the day ran 5 pm to 5 pm Pacific: 9 of 59 pieces
  since Sep 26 were counted toward the wrong day. Added a test that covers evening and DST. 45/45
  tests pass; service restarted, `/v1/me` 200.
- **D51 agreed: the user's day.** Per-user timezone (sent by the app, saved on the user), days start at
  4 am local, a day key stamped on every row beside UTC, the day never goes back. Written up in
  docs/architecture.md + diagrams/infra-user-day.md; build is TD-19. Founder wants daily in-app content
  (quizzes/exercises) — that is a separate discussion, not yet decided.
- **TD-19 built (D51):** every request carries the phone's timezone; the server saves it, works out the
  day (4 am start, never back) and stamps it on pieces, calls, events and words (1,223 older rows
  backfilled on restart, checked on a DB copy first). Cap and spend read the day; `/v1/me` returns
  `day`, `next_day_at`, `tz`. Widget uses the same 4 am rule on the phone (not the server's day: it must
  switch offline). Tests: service 49/49; iOS 35/36, the 1 failure is TD-15. Service restarted.
  **Founder to do:** install from Xcode; the widget should keep the same set past midnight and change after 4 am.

### 2026-09-28 — Siri word capture (D50, UX-15)

- **Constraint found first:** "Hey Siri, add the word *X* to RetAIn" in one sentence can't be
  built. App Shortcut phrases carry only values the app declares ahead of time (WWDC22: "it's not
  possible to gather an arbitrary string from the user in the initial utterance"); iOS 27 App
  Schemas cover fixed domains only. Founder approved the two-turn flow: "Add a word to RetAIn" →
  "Which word?".
- **Built:** `ios/RetAIn/App/Intents/AddWordIntent.swift` (asks for the word, re-asks if it isn't
  one word, calls the existing `addWord`, refreshes the widget cache, speaks "Added X" or "Saved X,
  but I couldn't find it in the dictionary. Check the spelling." for unverified words, shows a
  small card) and `RetAInShortcuts.swift` (4 phrases). The share sheet's one-word rule moved to
  `Shared/Sharing/WordInput.swift` so both paths use it; a punctuation-only share now gives no
  capture instead of an empty word. Runs inside the app: no new target, entitlement or server change.
- **Verified:** simulator build succeeds; the built app's App Intents metadata lists
  `AddWordIntent` with all 4 phrases. Unit tests 34/35 pass, including the new rule test and the
  existing share-capture test. The 1 failure is unrelated and older: the reader header shows
  "Sep 25" for 2026-09-26 in Pacific time → logged as TD-18 (later found to duplicate TD-15).
- **2026-09-30: founder confirmed Siri capture works on the phone.** Still untested: locked-phone run, and latency — a new
  word waits for its card call (p50 3.7 s; the 5 s hedge caps the tail), and Siri's time limit
  isn't confirmed. If too slow: return right after saving and let backfill build the card
  (server change, founder decides). Device test list: common word, rare word (*sesquipedalian*),
  a word already saved, a nonsense word.

### 2026-09-28 — Speed first: host order, Flash-Lite race, word-only live (D49)

- **Why the word-only arm was slow:** host choice, not the prompt. OpenRouter's default pick is
  weighted towards the cheapest host; a probe sent the same rewrite to each host: 10–118 s
  (Venice 146–191 tok/s, NextBit ~68, Reka/Novita 16–25; Makora, DeepInfra and Google Vertex
  refused with 429). Throughput sorting made things worse (runs 41/42: 11.9 s / 12.7 s).
  Google serves Gemma 4 only on its free tier (data used to improve products) — ruled out.
- **Built:** `PRIMARY` provider order Makora → Venice → DeepInfra (fallbacks allowed, ZDR only);
  `call_model` races Flash-Lite after 10 s (rewrite/repair) or 5 s (checks, cards); host logged
  per call (`calls.host`); `src/service/speed.py` report. 6 hedge tests; 44/44 service tests pass.
- **Measured (production path, same 10 pieces, minutes apart):** word only 9.1 s avg, 8.9 s p50,
  16.7 s max, all on Makora; with definitions 14.4 s avg, 42.4 s max, 3 Flash-Lite takeovers.
  Word-only made the default (`RETAIN_ENGINE_DEFS=on` reverts). Live transform after restart:
  3.1 s, all calls on Makora, host recorded.
- **Found:** TD-17 — daily cap and "spent today" compare a local date with UTC timestamps, so
  the day effectively runs 5 pm–5 pm Pacific (evening use counts toward tomorrow); this is also
  why two service tests failed last night. Low stakes while the founder is the only user.
- Word capture: card calls p50 3.7 s, p90 11.9 s (backfill) — the 5 s hedge now caps the tail.

### 2026-09-27 — Word cards from Wiktionary (D48, UX-4) + word-only prompt eval

- **Source research (n = 235 words):** commercial dictionary APIs ruled out (no permanent shared
  cache on public plans; Oxford enterprise only); iOS exposes no dictionary text. Wiktionary via
  kaikki.org's Wiktextract dump (CC BY-SA 4.0, 3.3 GB, download marked deprecated — our copy kept
  in `data/dictionary/`): 235/235 found, IPA 99%, modern usage example 62%. Spike:
  `spikes/wiktionary_coverage.py`. Decision **D48**. Diagram: `diagrams/flow-save-a-word.md`
  (new `diagrams/` folder for major architecture/UX moments).
- **Built:** `src/service/dictionary.py` (reference DB build in 23 s, lookups < 1 ms; redirect
  rules ran → run, ubiquitious → ubiquitous, adjectives stay: protracted, scathing; proper names
  dropped; fraught keeps its all-"obsolete" senses), `lexicon` + `senses` tables, `words.lexicon_id`,
  capture never fails on a model error, backfill of the 235 test words. iOS: `WordCardView`
  (meanings, examples, IPA + on-device speech, badges, Wiktionary credit), reader bottom sheet
  replacing the web popup, widget "+N more" and `retain://word/<id>`.
- **Tests:** service 36 pass (6 new card tests); the 2 failures (transform lifecycle, daily cap)
  predate this work. iOS 33/34 pass; the one failure is TD-15 (known date bug).
- **Eval (founder: "the LLM should only get the word"):** golden set, 30 pieces, Gemma 26B,
  runs 37 (with definitions) vs 38 (word only), blind-graded in session (grader not yet checked
  against founder labels). Wrong usages 17/99 (17%) → 10/91 (11%); idiomatic 34% → 43%; marks/piece
  3.3 → 3.0; cost −21%. **Latency 6.0 s → 13.0 s p50**, reproduced on 10 pieces (runs 39/40:
  16.0 s vs 5.9 s). Cause: host routing, not model work — same output tokens, no reasoning; a
  probe (9 calls per mode) showed word-only prompts landing on NextBit (5.4 s/call avg, up to
  13 s) vs Makora (1.9 s) with definitions. Production switch `RETAIN_ENGINE_DEFS` left **on**.

### 2026-09-28 — Home-screen widget: today's words (UX-14)

- Founder asked for a swipeable 5-words-a-day widget. WidgetKit can't take swipes (only
  button/toggle taps via App Intents), so: medium widget, one word at a time with part of
  speech and meaning, "n / 5" counter, › button to advance (wraps). Learning words only;
  meaning always shown (founder's calls). Founder waived the product discussion.
- Structure: the phone had no copy of the word list, so the app now writes `/v1/words` to
  `words.json` in the app group (`Shared/Store/WordsStore.swift`, same pattern as
  `ReadsStore`) whenever it becomes active and whenever Words loads, then reloads the widget.
  The widget picks today's 5 with a shuffle seeded by the local date (same set all day, new
  at midnight); its position lives in app-group defaults. New target `RetAInWidget`
  (`ios/RetAIn/Widget/`) compiles only the three Shared files it needs.
- Apple docs confirm a widget button "always guarantee[s] a timeline reload".
- Tests: `WordsStoreTests` 5/5 pass; full unit suite 30 tests, 3 skipped (no dev token),
  1 failure = known TD-15 date bug. Not done: simulator home-screen check (adding a widget
  needs manual gestures) — founder to add it on the phone after installing from Xcode.

### 2026-09-28 — Relaxed-usage PoC ("close enough" words)

Founder's north star: each word used in the right context, repeatedly. PoC: writer prompt
(`prompts/core-relaxed.md`), request (`RELAXED_REQUEST`) and usage checker
(`RELAXED_QC_SYSTEM`) accept right-meaning-but-not-ideal usage; `generate_piece(relaxed=True)`,
off in production. Replay: same 20 shares × 2 runs × {prod, relaxed} (80 runs, $0.10), then
all 197 placed words blind-graded by a Claude helper (2 natural / 1 close enough / 0 wrong).
- Words per 100 source words: 0.46 → 0.58 (+27%); stretches covered 83 → 101 of 144.
- Graded usable (natural + close): 0.40 → 0.53 per 100 (+31%); natural only 0.30 → 0.34.
- Wrong usages: prod 10/86 (12%), relaxed 11/111 (10%) — the rate did not rise.
- The strict checker would have rejected 24/109 relaxed words; the grader called 6 of those
  natural, 13 close, 7 wrong — the strict checker is noisy in both directions.
- Cost: mean latency 14 s → 36 s (median 6 → 18 s; cause not isolated), $ +18%.
- **Found: production already ships ~12% wrong usages** (deft tasks, tenuous gap, nascent
  for "newest") **and puts words inside direct quotes** ("succinct" in an Iranian
  diplomat's quote) — the checker and fact judge miss both.
- Caveat: one AI grader, not yet checked against the founder's labels (TD-13).

### 2026-09-28 — Density PoC: salvage drafts + stricter notes (no gain)

Founder: 235 learning words, density still ~1–2 per piece. Hypothesis (from one piece,
p_64e7: drafts of 9/8/2 marks shipped 2): (1) drafts with any off-list mark rank last,
(2) notes come back without a target word. PoC behind `generate_piece(poc=True)` (off in
production) + `prompts/transform-sentence-poc.md`; replay `spikes/density_poc.py` on the
founder's 20 most recent distinct shares, 2 runs per mode (80 runs, $0.08).
- **Density unchanged:** 2.33 → 2.30 words/piece; 0.49 per 100 source words both; 59%
  stretches covered both. Long (>250 w, n=22 runs): 3.27 → 3.41. Short (n=18): 1.17 → 0.94.
- Why (1) didn't help: production's retries on off-list marks were acting as extra rolls
  (18 retries vs 2); salvaging saves calls, not words. p_64e7 was an unlucky roll.
- Why (2) didn't help: the stricter note rule barely moved empty notes (25 → 23 drops).
- Side effect: long pieces 21.6 s → 12.9 s, cost −22%. Checker reverts 6 → 13.
- Conclusion: words aren't lost after the fact; the model under-attempts (~41% of stretches
  get nothing). Levers left: stronger model (TD-13), stretch length, gap-fill call.

### 2026-09-28 — X reader via oEmbed (D47)

- Founder's X share said "may need a login or a subscription" — our generic message. One probe:
  X redirects embedded web views to `x-safari-https://redirect.x.com/…` ("open in Safari"), so
  the hidden view fails at once. Disguising it as Safari was offered as possible and advised
  against (getting around a deliberate block); founder chose X's oEmbed instead, as it's free.
- Checked docs.x.com: oEmbed needs no login, no payment, no rate limit. One request for his
  post: 200, author + text, cut at ~280 chars ("executing similar… https://t.co/…").
- Built `XReader` (no web view): oEmbed JSON → the embed's <p> as text (line breaks kept;
  Apple's HTML import turns <br> into U+2028, normalized), trailing t.co link dropped,
  `x-oembed-cut` when it ends "…". Messages: not public (404), not a single post, short post.
- Tests: 2 new (cut post from X's real response; 404 / profile link / short post); 15 sharing
  tests pass. Live, 7 links: X 45 words 0.2 s; Reddit, Chrome, Facebook unchanged.
- Probes now live in a throwaway `Tests/ZZProbeTests.swift`, moved out after use.
- Device: X-app shares arrive as a link and go through oEmbed (2 posts, 270–272 chars, cut).
  Full text test: a tapped x.com link opens the X app (iOS universal links), so the link must
  be pasted into Safari's address bar. Then Safari's page script got the whole Ajzenstadt post
  (2,479 chars, ~400 words vs 272 via oEmbed), clean, no replies — but @mentions dropped
  ("Good article from\n\n, especially") and paragraph breaks lost (backlog UX-5).
- Built the agreed hint: readers can return a `notice`; the share sheet shows it as a banner.
  Cut X posts say "X shortened this post. For the full text, paste its link into Safari's
  address bar, then share from Safari." 15 sharing tests pass.

### 2026-09-27 — Facebook reader (D46)

- Founder: Facebook can't share a link to a comment, so a Facebook link means its post. He
  wanted messages as specific as Facebook allows when a post can't be read.
- Probed his 3 links logged out: public page post → the post (cut at "See more"; comments
  and the page's other posts on the same page); private group post → the group's front page
  (`/groups/<id>/`, name + "Private group · 70.2K members", no post); friend's post → `/login/`.
- Found: no Facebook share had ever reached the server as a link. The 17:44 unusable row
  (plain text, 1 word) was likely his Facebook share — Facebook sends the link as text
  (inferred). `ShareInput.promoteLinkText` now treats text that is only a web address as a link.
- Built `FacebookReader`: waits past `/share/` redirect pages; group front page checked before
  posts (its About text matches its preview text); finds the post by its preview text
  (og:description — Facebook's class names are generated), taps the post text's own collapsed
  container (the separate "... See more" button does nothing), retries until it grows.
  Messages: private group (named), login ("probably friends only"), anything else (generic).
  `PageLoader.wait` now returns false on timeout (it used to report success).
- Tests: 4 new (public post + See more, private group named, login wall, link-as-text); 13
  sharing tests pass. Live, 3 links: public post 618 words 1.3 s; group message named; login
  message. Full suite: 23 tests, only the D44 date test fails (known).
- Process slip: removing a probe with `git checkout` wiped uncommitted tests in the same file;
  re-added. Probes now go in a separate throwaway file.
- **Verified on device 2026-09-28 (founder: "works well"):** a sponsored post (ad) from
  Campers & Canopies BC was read (`facebook-post`), arriving as `public.plain-text` — confirms
  Facebook shares links as text. One unusable Facebook share 16 s earlier; founder closed it,
  no investigation.

### 2026-09-27 — Sharing rebuilt as readers per source; Reddit posts and comments (D45)

- Chrome worked on device (Wikipedia piece, `linkFetch: ok`). Reddit's Share button gave
  "Couldn't read this page". One diagnostic load (founder's link) showed why: Reddit serves a
  JavaScript check page first (1 word at 1.1 s; the real post at 2.2 s) and we read on the first
  load; and Readability picked a 463-word comment over the ~220-word post.
- Founder: a share should read what the user meant — the post or a comment. A comment link
  lands on `/comments/<post>/comment/<id>/` (verified with his r/economy link), so the link
  decides; no guessing. Founder accepted the Reddit terms risk for now (D45).
- Founder asked for a proper structure since sharing is core. Agreed and built (Strategy
  pattern): `ShareInput` (what arrived) → `ShareRouter` asks `SourceReader`s in order —
  Selection, SafariPage, PlainText, Reddit, WebPage — first to claim reads. `PageLoader` (hidden
  web view) now polls each reader's own "ready" test instead of trusting the first load.
  Replaces `ExtensionInput` + `PageFetcher`. Diagnostics/meta now carry `reader`.
- Tests: `Tests/SharingTests.swift`, 8 pass (routing order, capture/fallback messages, Safari
  header fields, loader waits past a check page, web page script, Reddit post / comment / old
  permalink / short post). Live probe (opt-in, 3 links): Reddit post 221 words 1.5 s, Reddit
  comment 125 words 1.3 s, Wikipedia 2,192 words 0.8 s. D44 date test still fails (below).
- **Verified on device 2026-09-27** (4 shares, all done, no unusable-share rows): Reddit post
  ×2 (`p_26294cec…`, 763 chars, u/Pelican_Ceramic · r/AskACanadian), Reddit comment
  (`p_bd92b31d…`, 627 chars, only the linked comment), Chrome fandom wiki (`p_64e7d6c0…`,
  web-readability, 6,530 chars). One word placed per Reddit piece (UX-1 density, not sharing).

### 2026-09-27 — Link-only shares read on the phone (Chrome; D37 fallback built)

- Founder: Chrome's Share button gave "Only a link arrived". Cause: only Safari runs an
  extension's page script (JavaScript preprocessing); Chrome sends `public.url` only. Evidence:
  all 6 diagnostics rows to date were URL-only unusable shares.
- Founder's learning: nobody will select text and share it. Every source needs a one-tap
  Share-button route; solve them one by one, open-web articles first.
- No decision change: D37 already allowed a URL fetch as the fallback for non-Safari apps.
  Built it on the phone, not the server (agreed): `Shared/PageFetcher.swift` loads the link in a
  hidden WKWebView (no cookies), waits for load or 10 s, runs the same `RetAInPage.js`.
  `ExtensionInput.readLink` runs it only when no usable text arrived. The sheet shows
  "Reading the page…" meanwhile. Diagnostics/meta carry `linkFetch` (ok / short / failed) and
  `extractor: fetched-readability`.
- Tests: 5 new in `Tests/LinkFetchTests.swift`, all pass; opt-in live probe
  (`TEST_RUNNER_RETAIN_NET_PROBE=1`): 3 pages — Wikipedia 2,192 words <1 s, a BBC URL 1,471
  words ~1 s (page identity unchecked), TechCrunch homepage 78 (not an article, expected).
- Found, not fixed: `ReaderPopupTests.testHeaderShowsDekAndSourceLine` fails — a date-only
  `published` ("2026-09-26") is parsed as UTC midnight and shown in local time, so Pacific
  shows Sep 25 (D44 header, `PieceHTML.displayDate`).
- **Pending:** founder device test from Chrome (3–5 open articles + 1 paywalled page).

### 2026-09-27 — Page metadata out of the body, into a reader header (D44, UX-11)

- Founder flagged CBC piece `p_0344f5cd95bd43ba`: summary, sub-headline, "Posted | Last
  Updated" line and an "audio version is AI-generated" note rendered as body paragraphs.
  Diagnosis: all four were in `source_text` (extraction, not the model). Readability kept
  CBC's header block; our 8-words-or-punctuation fragment rule passed it; and the byline /
  site / date the page script already extracted were dropped by `ExtensionInput.swift`.
  Sample: 4 of 8 readability pieces affected, all CBC.
- Founder rejected an LLM cleanup call (it adds wait). Built, deterministic
  (`ActionExt/RetAInPage.src.js`): short text the reader can't see (<80 words,
  `checkVisibility`) is removed before Readability; the fragment rule now runs first; leading
  datelines are dropped; a leading sub-headline, and a summary matching the page's meta
  description, move to a `dek` field (the summary only when a sub-headline or dateline
  confirms the header area, so a description that is just the lede stays in the body).
- Byline, site, date and dek travel app → service (4 new nullable `pieces` columns) → reader
  header under the headline ("Arden McLeod · CBC · Sep 26, 2026"). Never sent to the model.
- Found on the real page: CBC hides its summary at every width (`display: none`), so it is
  now dropped entirely, matching what CBC shows; the dek is the sub-headline only.
- Verified: iOS unit tests 10/10 (new: CBC fixture cut from the real page; lede-stays test;
  reader header + escaping); pytest 32/32; full real CBC page run in the simulator → body
  starts at the story's first paragraph, byline/site/date/dek correct. Service restarted,
  healthz ok, new fields returned. Existing pieces are unchanged (re-share to see the fix).
  Safari UI test not run.
- **Verified on device (same day):** founder re-shared the article → `p_2884d8f2c0ab4814`;
  body starts at the story, no dateline/audio note/summary; byline, site, date and dek
  stored; founder confirmed the header UI. (11.2 s vs 3.5–6.5 s recently — cause not checked.)

### 2026-09-27 — Reader font: New York + Dynamic Type (UX-9, partial)

- Founder asked which reading font the app uses (Georgia, fixed size) and what iOS uses for
  extended reading. Agreed: switch to Apple's New York (`ui-serif`, Georgia fallback) and
  follow the iOS text-size setting via `html { font: -apple-system-body }` (all rems scale;
  `p` 1.06rem → 1rem keeps the default size ~17px). CSS-only, `Shared/UI/PieceHTML.swift`.
- Verified: unit tests 7/7 pass; simulator Safari render of `PieceHTML.page` shows New York,
  scales at XXL (updated live without reload in Safari), and dark mode looks right.
  **Founder confirmed on device (same day):** New York shows, size follows the founder's system setting.

### 2026-09-27 — Notes allowed beside words (D43)

- Founder asked why the NZT-48 piece had substitutions/rephrases but no yellow notes. Log:
  the model wrote one on-topic note (after "Memory Loss", stretch 7) and `sentence_guard`
  deleted it because *grapple* was already in that stretch; stretches 6 and 8 stayed empty.
- Founder ruling (D43): the stretch target is a floor — notes stay where a word already
  is. Guard, prompt and SENTENCE_REQUEST changed; cap of one note per stretch kept; test
  flipped; 30/30 tests pass; service restarted, healthz ok.
- Rerun of the NZT-48 text 4× on the dev account (different 54-word list, ~$0.005): 5 words
  each, 1 note kept (in an empty stretch), 7 notes dropped — 1 for a quote, 1 for a
  QC-rejected word (astute), the rest "needs exactly one marked word". The D43 path (note
  beside a word) was not hit live; only the unit test covers it.
- Open: (1) gap-fill for stretches still empty after the guard; (2) why notes come back
  without exactly one <mark> — inspect raw model output before changing anything.
- Dev account's words replaced with a one-off copy of the founder's 235 (will drift).
- **Raw model output now stored:** `calls.response` (text as returned, before parsing or
  guard) + `calls.prompt_sha` (sha1 of the system prompt, 12 hex) for every call. No
  retention limit yet — decide before other users (with P2).
- **Bug found with it (unfixed, awaiting founder):** the model often `<mark>`s words that
  are NOT on the user's list inside notes (plasticity, overload, cognitive). The guard
  counts one mark and keeps the note; later the unlisted mark is unwrapped, so the reader
  gets a yellow note with no target word — pure added text. Rerun p_205aa1f52b474d2c
  shipped 3 such notes. Also explains many "needs exactly one marked word" drops.
- **Fixed (founder: "a note counts only when it carries a word from the list"):** before
  the guard, marks on unlisted words are unwrapped — their notes drop and their edited
  sentences revert to the author's text (D40 already says a sentence changes only to seat
  a target word; 4 such substitutions shipped in the same piece). Test added.
- Backlog TD-14: Langfuse tracing, around TestFlight.

### 2026-09-26 (night) — Engine switched to Gemma 4 26B (D42)

- Blind quality grading added to the harness (packets graded by Claude Code helper agents on
  the founder's plan, no API cost) plus role separation: writer-only runs, fixed checker, and a
  checker test against graded words. Findings in docs/model-bakeoff.md: Gemma is the better
  writer (21% vs 38% wrong raw; 11 vs 43 inventions), a weak self-checker (catches 55% of misuse;
  gpt-6-luna 91%).
- Founder decision D42: Gemma writes and self-checks via OpenRouter (ZDR hosts, thinking off);
  Flash-Lite is the fallback (TD-12 done). Service restarted; live test piece on Gemma: 3 calls,
  $0.00057, 12.3 s. Service now records OpenRouter's billed cost.
- Open: founder labelling session; grade the Gemma + luna split; privacy policy must name
  OpenRouter (AD-2).

### 2026-09-26 (evening) — Model research + standing eval harness

- Research (7 tracks, notes in `research_notes/`, report in `reports/LLM rewrite engine
  candidates 2026.md`): shortlist of models cheaper per piece than Flash-Lite, incl. Chinese
  open-weight (DeepSeek, Qwen, Xiaomi MiMo, Ant Ling) via Western zero-retention hosts,
  NVIDIA Nemotron, Gemma 4, gpt-6-luna. Founder rule: anything pricier per piece is out.
  claude-haiku-4-5 (fallback) may retire from 2026-10-15 → TD-12.
- Built `src/evals`: frozen golden set (30 pieces: 17 founder reads, 13 licensed; 51 words),
  runner = full production pipeline with the candidate in every role (via new
  `engine.pipeline_args`/`user_item`, so evals and service can't drift), per-call billed
  cost + reasoning tokens (callers take per-model `params`; OpenRouter route with ZDR),
  fixed grader + blind founder labelling page + kappa, leaderboard. 24 tests green.
- First runs: Flash-Lite $0.0042/piece, 4.8 s p50 (two runs agree); gpt-6-luna (reasoning
  none) $0.0027, 10.7 s p50, fewer words (fails validation → retries).
- Open (TD-13): grader choice (proposed gpt-6-sol), founder labels, OpenRouter key, shortlist runs.

### 2026-09-26 — Checks kept, regeneration dropped in sentence mode (D41)

- Founder asked to remove the idiom + fact checks to cut wait and cost. Evidence from the
  service log (19 idiom + 13 fact rejections, all real misuses or inventions, produced with
  the prompt rules in place) argued against; the checks cost ~0.9 s / ~$0.0009 per round.
  The expense was the full regeneration + second check round on 15/26 pieces.
- Built instead: in sentence mode, a rejected word's sentence loses its marks
  (`unmark_sentences` in src/generate.py) and `sentence_guard` restores the source
  sentence. No extra model calls. Rewrite mode unchanged. Test added (pytest 12 green).
- Measured on the 5 G2 fixtures: every piece 1 generate + 1 qc + 1 fact; avg 2.8 s,
  $0.0023. Two pieces had rejections handled by revert (ubiquitous, zeitgeist;
  corroborate — which had altered a Ben Crump quote). Rejected words confirmed absent.
- Visible side effect: coverage on these runs was 0–1 words per piece (2 pieces ended with
  0). That's the D40 coverage problem, not caused by this change, but the revert means no
  second attempt to place a word.

### 2026-09-26 (afternoon) — UX-13: Figma bar shapes, yellow notes

- Read the founder's three Figma nodes via Figma MCP: each bar is a filled "D" (flat left,
  curved right), a different curve per tier; note colour is now yellow #FFCE1F (was orange).
- Built as CSS masks from the exact Figma paths (`PieceHTML.swift`), stretched to bar
  height; widths 10/13/12 px. Dark mode = Figma colours (founder: looks good). Light mode:
  founder asked the assistant to choose — Figma hues darkened for cream: green #28a012 and
  cyan #0097a7 (≥3.2:1 contrast), yellow #d4a200 (2.2:1; darker turns brown). Disclaimer copy in `src/generate.py` updated (no more "dashed/dotted orange").
- Verified: sample page rendered in simulator Safari, light + dark, by eye. pytest 28
  green; service restarted, 200. iOS unit tests 7/7 green (after uninstalling the app
  from the simulator — it had been refusing to launch with "Launchd job spawn failed").
- Seen on render: a one-line bar is a short stub (10×~28 px). Founder to judge.

### 2026-09-26 (closing) — Tap hints, bracket bars, dark palette; handoff

- Margin bars became tap targets (left margin widened to 28px); tapping opens a hint card
  (bar sample + label + one line; founder-approved copy). Bars are now one thick "("
  bracket for every tier per the founder's mockup (colour-only; the hint is the
  colour-blind fallback); dark mode uses #2BFF06 / #00FFFF / #FF5F1F with words on a
  dimmed block. Verified by simulator renders in light and forced-dark; iOS tests green.
- Founder: shape still not the Figma one → Figma remote MCP installed (user scope) and
  authenticated; this session can't load its tools → UX-13 for a fresh session.
- Docs brought current for handoff: NOW block, backlog DEC-1 / UX-1 / UX-11 / UX-13,
  PRD D40 display clause. Commits are local; not pushed.

### 2026-09-26 (late night) — Tier colours; demo piece in the founder's account

- Founder's first real share (CBC wastewater, ~1,000 words, Readability-clean) placed 2
  words: the model attempted 6 across ~8 stretches, the checker rejected 4, the one note
  died with its rejected word. Engine was live (restart confirmed); UI showed no bars
  because only substitutions survived and they had none.
- Founder: highlights must follow the colour scheme and every change gets a bar. Now green
  (dashed) = substituted, blue (solid) = rephrased, orange (dotted) = note; bars merged
  per change and drawn as striped fills (WebKit drew dashed borders as one dash).
- Hand-built demo `p_demo_283d0c28f2` in the founder's account ("[Demo] …", words_used
  empty so it doesn't count as reading) — UI test only, not engine output.
- Open: model under-attempts and misuses words (6 tries / 8 stretches, 4 rejected) →
  candidate for the model evals (TD-13).

### 2026-09-26 (night) — Junk removal (Readability) and margin bars

- Safari extension runs Mozilla Readability 0.6.0 (vendored, Apache-2.0; founder-approved
  dependency) before the model: share bars, nav, footers and bylines leave the body; an
  opening headline becomes the title; short non-sentence fragments are dropped (RetAIn's own
  rule). Byline/site/date come back as separate fields (not yet shown). Text shared from
  other apps still arrives uncleaned.
- Reader: underlines removed. Margin bars per visual line — solid blue = rephrased, dotted
  orange = note; substitution gets no bar (its highlighted word is the change); word
  highlight is one colour. Snapshot of a real piece checked by eye.
- Tests: pytest 28; iOS unit 7 (new: page-script on a cluttered page; bars per tier).
- Still not live: service restart + phone rebuild pending founder.

### 2026-09-26 (evening) — Anchor trial: one word per ~120-word stretch

- Founder: per-paragraph is the wrong anchor (3 words in one paragraph and 0 in the next is
  fine); switched to ~120-word stretches, notes inline anywhere as long as they're marked.
  Checker stays as is, no re-runs; relaxing it is a future founder lever.
- Built: stretches cut in code and named in the request; guard anchors notes to the sentence
  they follow; inline note span (interim tinted italic, margin design pending). pytest 27,
  iOS ReaderPopupTests 3 green.
- Measured 15 pieces: 21/36 stretches, 1.5 words/piece (per-paragraph run: 2.4), 59% notes,
  longest word-free run median 193 words. Details: docs/poc2-transform.md §S1.
- Still not live (service restart + phone rebuild pending founder).

### 2026-09-26 (later) — SUPPLEMENT notes built in one call (D40 amended)

- Founder ruled one model call only (wait time beats a trial ratio). Notes are `<aside>`
  blocks written in the same generation; code checks them for free; fact judge skips them;
  D41 revert drops a note whose word is rejected. Reader: boxed "RetAIn note", tap explains
  it's added context; word tap still shows meaning. Disclaimer rewritten for sentence mode.
- Fixed on the way: `parse_output` dropped `<aside>`; `sentence_guard` collapsed a piece into
  one paragraph whenever the model split/merged paragraphs (likely UX-11's "blob").
- Measured (5 G2 fixtures): 12/24 eligible paragraphs covered, 3/2/7 substitute/rephrase/note,
  1.9–4.6 s, ~$0.0026/piece. Tests: pytest 19, iOS ReaderPopupTests 3, all green.
- Not yet live: service not restarted and the phone app not rebuilt (founder to choose when).

### 2026-09-26 — Density over fidelity: three embedding tiers (D40), step 1 built

- Founder ruled density beats fidelity: the product's value is their words inside what
  they read, and ~2.4/1,000 (≈1 per article) doesn't deliver it. Target is now **every
  paragraph of 25+ words carries a word**; tiers SUBSTITUTE → REPHRASE → SUPPLEMENT (added
  general-knowledge note, visually separate, up to 50% of words as a trial) → **D40**.
- Built step 1: `sentence_guard` tags each edited sentence with its tier (decided by a
  word-level diff: ≤4 words changed = substitute, else rephrase) and stores the original
  (`data-orig`). Reader: rephrase = dashed underline; tapping a sentence reveals the
  original, tapping the word still shows its meaning. Tests: pytest 11 green (4 new in
  tests/test_guard.py); iOS ReaderPopupTests 2 green.
- Next (step 2): permissive REPHRASE prompt, measure paragraph coverage on the 5 G2
  fixtures; build SUPPLEMENT only if coverage falls short.

### 2026-09-25 — Apple Developer enrollment: individual (D39)

- Founder asked whether he needs a company for the paid Apple Developer Program. Apple's
  docs checked: individuals can monetize fully (Paid Apps Agreement, 15% Small Business
  commission). Organization enrollment needs a D-U-N-S number, an email on the company's
  own domain and a website, and the consulting corp has none of these. **Ruled D39:**
  enroll as an individual now; revisit the corp before public launch, together with P2.
- Next: founder enrolls and sends the Team ID; assistant sets `DEVELOPMENT_TEAM` (replacing
  the personal team UKGU6PX43H in project-device.yml), regenerates, verifies signing.

### 2026-09-24 — PoC 1 closed; pivot to on-demand transform (D34)

- Founder returned after ~6 weeks away: never formed the habit during PoC 1; first
  framing was "a feed each user finds interesting is Meta's billion-dollar problem".
  Assistant pushed back on that half (finite rituals like Espresso/Wordle/Dracula Daily
  work without personalization) — founder's sharper reason landed: **those are content
  businesses, and he doesn't want to be in one.** Agreed as the true root cause.
- Data pulled from `generated_pieces`: 7 days, 29/10/6/2/7/3/2 pieces. Criterion 1
  failed; retention mechanism never tested.
- Pivot conversation: "RetAInize" whatever the user is reading, on demand, no scheduler.
  Founder deferred engine mode (substitute vs rewrite) and monetization; asked for UX +
  technical feasibility on iOS. Assistant's read: iOS has no in-place hook for other apps
  (unlike Android); share sheet is the universal entry; Safari action extension with JS
  preprocessing is the strong case; native Reddit/X are fair, Facebook/Kindle poor.
  All unverified against Apple docs — that is spike S2/S3.
- Written this session: docs/poc2-transform.md (spec, hypothesis v2, entry-point table,
  success criteria, spikes S0–S5, backlog epics A–E), PRD §2 v2 hypothesis, §7 outcome
  block, §7b, §8 supersession note, §9 browser-plugin item, D34. CLAUDE.md phase updated.
- **S0 built and smoke-tested** the same session: `/transform` page, `POST /api/transform`
  (JSON or form), `user_text` items, `prompts/transform.md` (fidelity first, keep shape,
  source register wins), `transform_menu` (fewest-servings-first sort, no caps). One
  forum-style test post: 4 words placed, 1 correctly QC-rejected, length and facts
  preserved; test rows deleted afterwards. launchd server restarted; `/transform` answers
  via Tailscale.
- **Shortcut built live with the founder** (five actions: Get Clipboard → Get Contents
  of URL POST JSON → Get Dictionary Value read_url → Text → Open URLs). First run failed
  with "Can't reach your Mac": the POST arrived but the page's fetch never left the
  phone — iOS *Limit IP Address Tracking* routes insecure HTTP through Apple's relay
  and drops it. Turned off per network; second run worked (639 chars → 3 words, 188
  words, `section=shortcut`). Durable alternative noted: HTTPS via `tailscale serve`.
- **Founder ruling (D35):** technical feasibility is the gate; habit count is an
  observation. Founder walked through the final UX (share → sheet over the host app →
  read → swipe down; copy saved to My Reads) and confirmed it. Assistant's caveat on
  record. Backlog rebuilt in docs/poc2-transform.md §8 as Phase 0 gates (G1–G4) →
  Phase 1 rulings (P1–P3) → Phase 2 MVP (M1–M9) → Horizon 3, each with an owner,
  blocker and done-when. Spec §6 success criteria rewritten to the four gates.
- **G1 in the simulator (same evening):** Apple docs verified (JS preprocessing key
  current, iOS 8+); throwaway Xcode project via xcodegen (installed with permission);
  in-app paste path 6.6 s / 37 MB; Safari action extension via a UI test that drives
  Safari's More → Share → RetAInize: page text returned from `<main>`, 41 ms launch at
  21 MB, 4.9 s transform, 55 MB with the rendered sheet, app-group handoff ok. iOS 26
  hides Share inside "More"; `innerText` misses collapsed sections.
- **Founder pasted 5 real pieces** (tech news ×2, Sedaris essay, local news, Reddit
  post) → G2 ran the same evening. Result: fidelity vs density trade-off is stark —
  see NOW block. Engine is now the top risk, ahead of iOS.
- **G4 competitive scan** delivered by a research agent → docs/competitive-scan.md.
- **G3 link-intake legality** delivered by a research agent → docs/link-intake-legality.md.
- **Founder rulings D36 + D37** (relaxed fidelity on Gemini; link intake out). Assistant
  flagged that G2's invention rate was per-embed, not occasional, incl. one fabricated
  attribution; ruling stands with the facts/attributions line as the guardrail.
- **Fact-QC judge + paragraph repair shipped** (founder-approved, Gemini only): flags
  hard inventions per D36, feeds D29 regeneration, repairs or drops residuals instead of
  un-highlighting. Judge-on numbers on the 5 pieces: 5.6 marks/1,000 w, length ×1.06,
  zero invented attributions in the highlighted sentences (vs 8.1/1,000 unguarded).
- **M1 built the same evening** (see NOW block): service package, launchd agent, curl
  end-to-end pass, cost telemetry itemised per call. Funnel pending the admin console.
- **M2 built overnight** (plan approved by founder): `ios/RetAIn/` app shell with both
  extensions; unit + UI tests pass in the simulator against the live service. Two
  simulator gotchas recorded in code: `AsyncLineSequence` drops the blank lines that
  delimit SSE events (parser flushes on the next `event:`), and the simulator does not
  share keychain items with extensions (app-group defaults fallback, simulator only).
- **P1 done:** PRD §8 rewritten to the PoC 2 MVP shape. Founder's pending list: Apple ID
  in Xcode + phone (G1 device checks), P3 thresholds, P2 monetization when usage data
  exists.

### 2026-08-08 — Coherence research sweep (founder-commissioned)

- Founder: feed "feels incredibly random — not useful to anyone this way"; asked
  for creative out-of-the-box research on sources + organization.
- Two parallel research agents ran: (1) corpora sweep — 15 new sources verified
  by fetching license pages (top finds: Public Domain Review CC BY-SA essays,
  NOAA dive logs PD, Wiktionary etymologies — biography of the reader's own
  words, NPS narratives, Wikipedia film plots; ruled out with receipts: Old
  Bailey and Founders Online both CC BY-NC, ESA text no-derivatives) →
  docs/content-sources.md sweep-2 section. (2) coherence patterns — 12 patterns
  with evidence (Dracula Daily 1,600→200k subs serializing a PD novel on its
  in-story dates; Espresso finishability; flagship-item products; recurring-cast
  effects; content-denominated progress).
- Synthesis: **docs/digest-structure-proposal.md** — named-rubric edition (cold
  open, Anniversary spine, Serial with seasons, weekday Rotating Desk,
  Conversation with recurring cast, demoted headline Shelf, designed ending).
  All rulings pending founder; nothing built.

### 2026-08-07 — The reading finding; density-first locked for calendar slots (D33)

- **Founder's core PoC finding after 2 days of reading:** he naturally skips
  content blocks without highlights and reads only highlight neighborhoods.
  N=1 by design (D1) — density isn't a nice-to-have, it's the product. Also
  implies the proprietary channel (engineered density) is the real main course;
  rewrites can't fully get there (foreshadowed in docs/proprietary-generator.md).
- Density-first A/B run at founder's request (same sources he'd read, same
  offered menus, real QC): worst news piece 0.4→2.6 marks/100w; century
  2.1→2.8. Costs measured honestly: ~30% forced-embed attempts under pressure
  (QC absorbed), and 2 invented specifics on news content ("EUR 0.10/kg",
  "Spain leading") — word-QC doesn't police facts. Compare page:
  output/compare-density.html.
- **D33 locked:** density-first prompts for On This Day + century wrappers
  (free restructuring, adjacent common-knowledge context, facts sacred; century
  target 250-400); news/GV stays source-close pending fact-QC; every piece's
  attribution now carries an AI-rewrite disclaimer. Next up for discussion:
  founder's "other things" — and the proprietary generator still gates on
  interest areas + recurring-cast call.

### 2026-08-05 — Density investigated; process failure; founder rulings

- Day-5 OTD came out 3/9 blocks. Diagnosis (solid): the D14→QC→D29→D31 chain
  compounds on death-heavy dates, AND least-served-first menus progressively
  concentrate never-placed words ("the buffet of rejects") — density decays daily.
  `corroborate` failed QC three runs straight; three rolls all produced 4 marks.
- **Process failure:** assistant shipped two product-shaped fixes (grim-event
  selection filter, menu mixing) and churned the day's OTD piece without
  discussion, then tried to commit. Founder stopped it. Both reverted. Lesson
  saved to persistent memory: diagnose freely, decide jointly, THEN code.
- **Founder rulings:** (1) D14's embedding guardrail REMOVED everywhere — words
  may sit in death/tragedy passages; QC judges idiomatic fit only (PRD D14
  amended, D31 consequence note obsolete). (2) Best-of-3 validation retries
  kept. (3) Word list grown 30 → 50 (founder asked for 20 more; professional
  register; also naturally dilutes the leftover-menu problem).
- **D32 (founder, same session):** menus = full active word list, soft-priority
  ordered (due → fewest servings), D27 caps the only hard filter; offered menus
  now logged per piece (skip-rate data); proprietary channel will take inverse
  priority (hard words get engineered premises). Implemented in
  build_digest.menu_for + serve + generate; today's calendar pair rebuilt under
  D32 + new D14.

### 2026-08-03 — D31: On This Day renders only word-bearing blocks

- Founder call: every rendered block should earn its place. Implemented as a
  render-time filter after QC (model still covers all events — no incentive to
  force words; wordless and QC-emptied blocks drop at render). Tested on Aug 3:
  9 generated → 6 rendered, one word each. Flagged + accepted consequence:
  D14 + D31 means tragedy events never appear in this slot.
- Git permissions: assistant blocked (correctly) from self-granting; rules given
  to founder to add via /permissions. Commit batching adopted — milestone/session
  commits instead of per-feature. serve.py + D31 currently uncommitted, pending.
- Mobile access decided: **Tailscale to the Mac** (over Fly.io deploy and a static
  Vercel archive — founder pick; full live experience, free, private). Vercel's
  limitation noted: static hosting can't run the tap-to-rewrite core.
- **Mobile access LIVE (2026-08-04):** Tailscale installed + signed in (needed the
  classic extension-approval reboot); phone URL:
  `http://rays-mac-mini.tailb493b3.ts.net:8484` (fallback `http://100.69.114.50:8484`).
  Server now runs as a launchd agent (`com.retain.server`, auto-start on boot,
  KeepAlive, logs at ~/Library/Logs/retain-server.log). Mac mini never sleeps
  (verified pmset) — it's now the always-on PoC appliance.

### 2026-08-02 (even later) — The real D17 experience: reading server with on-click rewrites

- Founder course-correct: the static 4-piece digest had the algorithm picking his
  reading — D17 explicitly decided the opposite (calendar pair pre-rewritten +
  headline menu; tapping triggers the rewrite in real time). Assistant under-built;
  no PRD change needed, just the correct implementation.
- `src/serve.py` (stdlib, port 8484): edition page (pills + calendar pair inline +
  12 taste-filtered headlines across GV/SE/NASA), `/read` shell with the "working
  the magic" moment, `/api/rewrite` runs the full pipeline (validation, QC, D29
  regen) on click in ~7s and records the read. **Serving semantics improved:
  only clicked pieces count** — words served == words actually read. Background
  pantry refresh when news is >20h stale. Read items show ✓ and stay listed.
- Verified live: click → 6.9s → 5 clean embeds, ledger row written, pills and
  ✓ markers update on return to the edition page.

### 2026-08-02 (later) — Digest builder shipped; Edition 1 built; 14-day run begins

- Founder reprioritized: habit test first, proprietary generator after (design
  captured in docs/proprietary-generator.md so nothing is lost).
- `src/build_digest.py`: one command → today's edition. Refreshes pantry
  (fetch never blocks), schedules words (expanding intervals [1,1,2,4,7,12,20],
  D27 stage caps: new 3/day, mature 1/day), fills slots (calendar pair + tasteful
  GV pick + SE/NASA rotation), assembles a finite edition (D22 "you're caught up")
  with a 6-headline pantry menu for tomorrow (D17 founder-picks). Idempotent per
  day; failed slots degrade gracefully. Serving stats: `generated_pieces.digest_date`
  (NULL = test piece); words_used now records actually-marked words, not the
  model's self-declaration. `generate.py` refactored: `generate_piece()` is a
  library function.
- Founder feature request, shipped same session: word-pill strip at the top of
  every edition — all 30 words as pills, today's served ones highlighted and
  tappable for definitions. Fixing it exposed a rebuild bug: --force after a
  fresh fetch could swap slot picks and orphan same-day ledger rows (phantom
  servings) → rebuilds now keep the original lineup and orphans are cleaned.
- **Edition 1 (2026-08-02): 4 pieces, ~6 min, 18 servings, 9 distinct words,
  0 empty popups.** QC earned its keep in one build: caught words placed in a
  martyr story (D14), killed a wrong `corroborate`; two `candor`s hit the
  last-resort unwrap floor. Watch: if last-resort fires often, D29's regen may
  need a second attempt.

### 2026-08-02 — QC UX fixed (D29); house voice created (D30)

- Founder caught the demote-don't-delete flaw: readers *know their words* — a
  QC-rejected word left unhighlighted in text is out of context and confusingly
  untappable. **D29:** QC failure now regenerates the piece with the word removed
  from the menu and explicitly forbidden; un-highlighting is only the last-resort
  floor. Verified with a forced-failure test (word absent from final piece; the
  regenerated piece gets its own QC pass). MVP note: QC + regen complete behind
  the streaming moment.
- **D30 house voice** in core.md (founder: chameleon rewriting undermines the
  register vehicle; ESL constraint — support, don't compete): one publication,
  slot inflections. A/B on 3 slots at `output/compare-voice.html` — awaiting
  founder ratification of the voice text. Also fixed stale "3 or 4 words" line
  in core.md contradicting D28.
- BC years now normalized in code (`-30 BC` → `30 BC`; prompt-only was flaky).

### 2026-08-01 (night) — Pantry widened: NASA + Stack Exchange live; fact tripwire added

- NASA: pure config addition to `fetch_rss.py` sources + a generic `paragraphs_only`
  content filter (its feeds ship whole-page WordPress markup; prose lives in `<p>` tags).
  Two feeds live (breaking news + science), 15 items in pantry.
- Stack Exchange: new `src/fetch_stackexchange.py` (API, 2 requests/site, anonymous
  quota 300/day) — top-voted evergreen classics + each question's top answer as one
  pantry item. 7 sites from the licensing research, 84 items in. New `prompts/qa.md`
  advice-column wrapper; SE attribution branch (both authors, share-alike note).
- End-to-end verified on both: the classic "automated my job" Workplace piece (advice
  shape lands, counsel faithful to the top answer) and a NASA Starship piece — which
  close-read caught inventing "1.2% scale model" (source says only "scale models").
  QC checks words, not facts → added `invented_numbers` tripwire to validation:
  every digit sequence in a piece must exist in the source, else retry + loud warn.
  news.md also hardened ("if the source gives no figure, give none").
- Density floor observed working live: technical NASA content ran 3 marks/400 words,
  retried, warned. Watch list: number-dense technical pieces may stay below floor.

### 2026-08-01 (later) — Density fixed at the right lever; QC gate shipped (D28; D19 re-amended)

- Founder: density too low — people come to retain words, and some blocks had none.
  A/B found the root cause: the hardcoded "use 3-6" in `generate.py`'s user message
  anchored every piece at ~5 marks; wrapper-prompt density rules did nothing (and once
  misplaced a word into the 1946 pogrom block — D14 violation). The same rule in the
  user message: 5–7/7 eligible blocks filled, zero D14 violations across 6 trials.
- Shipped (D28): strong density instruction in the user message; density floor
  (≥1 mark/~100 words) added to mechanical validation; retry now keeps the better
  of two attempts. Tragedy blocks stay word-free by design — density can't fill them.
- Shipped (D19 ON): per-word QC judge on the production model chain, demote-don't-
  delete (bad marks un-highlighted, text intact), fail-open. Validated on planted
  failures: caught both real ones incl. a D14 placement; passed transitive
  *coalesce* — correctly (MW attests it; assistant's flag was over-strict).
- Live verification: both calendar wrappers pass attempt 1, all embeds clean on
  close-read, no false demotions. Cost adds ~$0.0005/piece.

### 2026-08-01 — Calendar format hardened; validation closes the empty-popup gap

- Prompt work (started evening of 08-01, verified + committed just after midnight):
  onthisday rebuilt as one block per source event (year line, 40-70 words each, full
  coverage mandatory, BC years humanized); century + core mandate HTML-only bodies;
  core adds "only candidate-list words may be marked."
- `generate.py` grew mechanical validation (marks present / HTML / no `**` / all
  source years covered) with one retry, mirroring the descoped QC gate's shape.
- Close-read of the evening's pieces caught a real reader-facing bug: Flash-Lite marked
  `corroborate` when it wasn't on the candidate list → empty tap-to-reveal popup.
  Fixed twice over: unlisted marks now trigger the validation retry, and any that
  survive are unwrapped to plain text (never an empty popup). Kicker date switched
  from UTC to local (pieces after 5pm local were stamped tomorrow's date).
- Verified live: fresh onthisday + century runs both passed validation on attempt 1 —
  all 9 events covered incl. 30 BC, every mark defined, no markdown leakage. Word
  usage clean on close-read (two borderline-but-defensible: "deft sense of urgency,"
  "diplomatic impasse" for a policy dilemma). Not a D19 re-open trigger.

**Open items on founder:** none blocking — word list curation in `data/words.json`
ongoing (30 seed words in; founder knows few of them, ideal for PoC).

---

## Log (newest first)

### 2026-07-31 — QC descoped; first commit; GitHub connected

- Founder descoped the QC gate for PoC (D19 re-amended with revisit triggers) — evidence
  was Haiku-era; Flash-Lite runs 14/16 clean. Assistant close-reads remain the only
  misuse detector; a hard Flash-Lite misuse re-opens the decision.
- PROGRESS.md created (this file) as the standing catch-up log.
- **First git commit** (b9a7ec0, 24 files) after a week untracked; pushed to
  github.com/nurgazik/RetAIn over a fresh personal SSH key (work deploy key untouched),
  wiping a 4-month-old unfilled SpecKit template after inspection confirmed it held
  no product content.

### 2026-07-26 — Model question settled: Flash-Lite wins; density design corrected

- Founder corrected the scheduler mental model: same-day recurrence of a word across
  pieces is *desirable* (dense early exposure), not forbidden → **D27** (due-pool menus,
  stage-based per-word daily caps, word-servings/day as PoC retention metric).
- Prompt tightening A/B (v1 vs v2 calendar pieces): fixed the specific failures, new
  ones appeared — proved prompt-only mitigation insufficient → **D19 amended: QC gate
  mandatory** (~$0.001/piece, runs behind streaming, demote-don't-delete UX).
- Model testing marathon: Kimi K2.5 (4/4 clean words but 115s always-on reasoning —
  rejected), o3-mini effort sweep (low/medium/high dose-response: word discipline scales
  smoothly with deliberation), **Gemini 3.1 Flash-Lite discovered: 3s, $0.0017/piece,
  clean** → 3-article head-to-head vs Haiku across all wrappers → Flash-Lite 10/11
  clean vs Haiku ~9/16 → **D5 flipped: Flash-Lite primary, Haiku fallback**.
  `generate.py` switched and verified live (Dimash piece). Full record:
  docs/model-bakeoff.md. Unit economics now ~$0.40/mo worst-case heavy user.

### 2026-07-25 — Sources un-fragiled; digest experience designed; calendar pair built

- Gemini deep-research sweep (founder-commissioned after rightly rejecting my premature
  single-anchor acceptance) + our license verification → fresh pool 1 → ~6 sources
  (NASA daily PD, SciDev CC BY verified, OWID, GOV.UK, World Bank) + evergreen additions
  (OpenStax, Wikisource, Rijksmuseum CC0, Europeana, Chronicling America). ND/NC traps
  confirmed everywhere in nonprofit journalism. docs/content-sources.md expanded.
- Digest experience settled after UX-pattern research (Espresso/Wordle vs inbox-guilt
  evidence): **D20** fully on-click generation (no pre-gen), **D21** calendar pair
  (On This Day + News From 100 Years Ago), **D22** finite edition + one re-deal,
  **D23** Saved shelf cap 10, **D24** permanent My Reads with status-colored highlights.
  Data model vocabulary agreed (**D25** exposure: offered→seen→opened; **D26** word
  lifecycle learning/retained/archived) → docs/architecture.md.
- Built both calendar fetchers + `generate.py` (production Haiku path then). loc.gov
  bot-walled from sandbox → pivoted century-news to Internet Archive (equivalent, PD).
  First real generated pieces revealed 3 word-quality failures → QC debate began.
- Founder memory noted: prefers meticulous research + joint decisions on fundamentals.

### 2026-07-24 — Pipeline born; world rewrote the source plan; first bake-off

- Built `store.py` (SQLite pantry), `fetch_rss.py`, prompts (core + news wrapper).
  **Discovered VOA dormant (since 2025-03) and Wikinews closed (2026)** → Global Voices
  promoted to news anchor (**D16**); taste filter validated (44/89 GV items excluded).
- First end-to-end piece: Brewarrina fish traps (founder approved quality). Candidate-
  pool browser built. Founder browsing the pool out-picked the algorithm → **D17**
  hybrid layout + streaming "working the magic" (later superseded by D20 full on-click),
  **D18** "the more you read, the more we serve" (no quotas), **D19** original no-QC
  posture (later amended).
- API keys added (.env.local, gitignored). **Blind 4-model bake-off** (Haiku/Sonnet/
  gpt-5-mini/Gemini 3.6-flash) → Haiku won on cost×speed×quality (D5, later updated).

### 2026-07-23 — Feed mechanics designed

- Freshness spectrum (perishable/evergreen/calendar/generated), pantry-and-chef split,
  served ledger, per-slot fallback ladders, **D14** taste guardrail (no vocabulary
  embedding in tragedy), **D15** pipeline architecture → PRD §4 + docs/architecture.md.

### 2026-07-22 — Project founded

- PRD created: problem, hypothesis (spaced repetition hidden in engaging reading),
  three horizons (PoC/MVP/Future), decisions log started (D1–D13 over the day).
- Content-source licensing research: CC-license taxonomy, The Conversation ruled out
  (ND), VOA/Wikinews/GV identified (world later revised this), Stack Exchange/Gutenberg/
  PLOS/US-gov verified usable → docs/content-sources.md.
- 30 seed words created (data/words.json); control group descoped from PoC; git repo
  initialized (still uncommitted).
