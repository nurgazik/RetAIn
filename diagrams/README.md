# Diagrams

Drawings of RetAIn's main user flows, the evals that test them, and the machinery underneath.
Each is a Markdown file with a [Mermaid](https://mermaid.js.org) diagram: plain text, so it diffs
in git, and GitHub draws it (in VS Code: the "Markdown Preview Mermaid Support" extension, then
Cmd+Shift+V). One file per flow, one per eval; link its PRD decision and list it here.

**Naming:** `flow-` = something the user does · `eval-` = a test we run while building ·
`infra-` = machinery under every flow.

## User flows — where models run for the user

In every flow, blue boxes are a model writing text, orange boxes a model answering yes/no or
choosing (a live quality gate), dashed grey boxes plain code.

| Diagram | What the user does | Models in it | Decision | Status |
|---|---|---|---|---|
| [flow-share-an-article.md](flow-share-an-article.md) | Shares or pastes something they're reading, reads it back with their words | writer · word checker · fact checker | D40, D41 | live |
| [flow-save-a-word.md](flow-save-a-word.md) | Saves a word (share sheet, Siri, word list) and gets its card | example writer · spelling check (Gemma + Jev) · card writer · word anatomy (DeepSeek) | D48, D50, D103 | live |
| [flow-fill-in-the-word.md](flow-fill-in-the-word.md) | Fills the blank in a sentence | sentence writer (only when the user has answered every banked sentence for the word); the answer is checked by code | D53, D56, D60, D73, D102 | built |
| [flow-hangman.md](flow-hangman.md) | Guesses a word letter by letter from its meaning | none (code only) | D69, D102 | built |
| [flow-use-it-or-explain-it.md](flow-use-it-or-explain-it.md) | Sees a word alone; uses it in a sentence or explains what it means, gets a verdict | sentence judge · feedback writer · meaning judge | D53, D78 | built |
| [flow-daily-session.md](flow-daily-session.md) | Opens Practice and does today's 5 of each: the exercise with the shortest stroke first, so fill-in → hangman → use it when level; an end screen, then Keep going in threes | none of its own (each card is one of the exercises above); one exercise alone from its card below (D98) | D85, D86, D98, D99, D101 | built |
| [flow-discover-words.md](flow-discover-words.md) | Swipes through word cards: right to retain, left to skip, "I know it" button; taste and horizon cards 1:1 | BGE embeddings of your words (once each; eval `src/evals recommend`); pool labelled once; Retain runs save-a-word | D97 | built |
| [flow-see-it-in-action.md](flow-see-it-in-action.md) | Opens a word's card and watches it in film and TV clips (PlayPhrase.me) | none (a link out) | D75 | built |

## Evals — tests we run while building, never on a user's request

Each eval tests one model step from a flow above against a frozen set of known answers, to pick
the model for that step (and re-check it when instructions or models change). Every yes/no,
choice or score step also gets a Jev run (D54).

| Diagram | Tests which step | Status |
|---|---|---|
| [eval-article-rewrite.md](eval-article-rewrite.md) | share-an-article → writer | built |
| [eval-word-checker.md](eval-word-checker.md) | share-an-article → word checker | built; Jev next (TD-21) |
| [eval-sentence-judge.md](eval-sentence-judge.md) | use-it-or-explain-it → sentence judge | built (TD-20); Jev tested (TD-21) |
| [eval-sentence-feedback.md](eval-sentence-feedback.md) | use-it-or-explain-it → feedback writer | built 2026-10-04 (D55) |
| [eval-meaning-judge.md](eval-meaning-judge.md) | use-it-or-explain-it → meaning judge | built 2026-11-25 (D78); founder labels pending |
| — | share-an-article → fact checker | **missing** |
| [eval-spelling.md](eval-spelling.md) | save-a-word → "did they mean…?" judge (replaces the "real word?" check, D96) | live 2026-12-10: Gemma + Jev agree, Jev ≥ 0.7 |
| — | save-a-word → example writer | **missing** |
| [eval-word-anatomy.md](eval-word-anatomy.md) | save-a-word → word anatomy | live 2026-12-18 (D103): DeepSeek v4.1 Flash |
| [eval-fill-sentence.md](eval-fill-sentence.md) | fill-in-the-word → sentence writer | built 2026-10-04 (D55) |
| [eval-lookalikes.md](eval-lookalikes.md) | fill-in-the-word → hint lookalike writer | run 2026-10-06 (D58) |

## Infrastructure — under every flow

| Diagram | What it shows | Decision |
|---|---|---|
| [infra-model-fallback.md](infra-model-fallback.md) | How any model call stays fast: fixed host order, a backup model races a slow one | D49 |
| [infra-user-day.md](infra-user-day.md) | How each request works out the user's "today" (timezone, 4 am start, never back) | D51 |
| [infra-phone-build-loop.md](infra-phone-build-loop.md) | How a feature goes from the founder's phone (Remote Control) to his iPhone: simulator check, then direct install at home or a tailnet-only install link away | CLAUDE.md "Phone-driven loop" |
| [infra-practice-day.md](infra-practice-day.md) | What starts the daily practice, how rounds are prepared, and what carries over to the next day | D56, D57, D60, D66, D72, D79 |
| [infra-streaks-and-shown.md](infra-streaks-and-shown.md) | What the phone and server record (events, answers, word history), how streaks and word stats are worked out from it, and the daily greeting that shows the streak | D74, D104 |
| [infra-points.md](infra-points.md) | How XP is worked out from stored answers, games and reads, where it shows, and where the future currency ledger and leaderboards attach | D76, D101 |
