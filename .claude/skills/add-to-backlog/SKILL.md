---
name: add-to-backlog
description: Turn an idea, bug or chore into a user-story backlog item in docs/backlog.md — checks duplicates and dependencies, states the trade-off, files it under an epic. Use when the founder says "add it to the backlog", "add this to the backlog", "backlog this", "put this on the backlog" or "log a bug".
---

# Add it to the backlog

Turns what the founder just described (or what "it" refers to in the conversation) into one
row in `docs/backlog.md`. Inspired by community skills: deanpeters/Product-Manager-Skills
`user-story` (Cohn format + Given/When/Then) and b33eep/claude-code-setup `user-stories`
(story types, INVEST; adapted from alirezarezvani `agile-product-owner`, MIT).

Adding a backlog item is **not** a product decision: never write a D-n entry in PRD.md here.

## 1. Pin down what "it" is

Take the idea from the founder's words, or from the conversation if they say "it" / "this".
You need three things: **who** benefits, **what** they want to do (or what is broken), and
**why** it matters. If any of the three is unclear, ask about just that part in plain prose
(no multiple-choice menus), then continue. Several ideas in one request → one row each,
shown together before writing.

If the founder says "someday", "later" or "future", ask whether it belongs in PRD.md
§9 Horizon 3 (parked ideas) instead of the backlog.

## 2. Check duplicates and dependencies

Search `docs/backlog.md` (all epics, the "Decisions pending" table, the done ledger),
`PRD.md` (decisions log D1–D77+ and §9 Horizon 3) and the NOW block of `PROGRESS.md`.
Sort every hit into one kind:

| Kind | Meaning | What to do |
|---|---|---|
| Duplicate | Same idea already logged | Stop; offer to update that item instead |
| Depends on | Must land first: a pending decision (DEC-n), an unbuilt item, or a D-n decision the story must respect | List it; if still open, say so (INVEST "Independent" fails — fine to log, just visible) |
| Blocks | An existing item this one unblocks | List it |
| Related | Same area, neither waits | List it |

If a predecessor is a pending decision, also add the new id to that DEC row's **Blocks** column.

## 3. Write the story

Pick the type and template. Use a RetAIn persona, never a bare "user": **a reader**
(an advanced ESL speaker using the app) or **the founder/operator** (running the service,
the business, the App Store).

| Type | Template |
|---|---|
| Feature / improvement | As a [persona], I want to [action] so that [outcome] |
| Bug | As a [persona], I expect [behaviour] when [condition] (+ what happens instead, and the evidence) |
| Tech debt / enabler | As the operator, I need [technical work] so that [capability or risk removed] |
| Admin | As the founder, I need [task] so that [business outcome] |

Rules:
- The "so that" states the motive, not the action restated. ❌ "I want a hint button so
  that I can see a hint". ✅ "…so that I can recover a word I half-remember without giving up the exercise".
- Describe the outcome, not the solution, unless the founder already chose the solution.
- Write **2–4 done-when checks** in Given / When / Then form, one When and one Then each.
  Needing more than one When or Then means the story should be split.
- INVEST check (Independent, Negotiable, Valuable, Estimable, Small, Testable). If it
  covers more than one thing, split it and say so.

## 4. Choose the epic

Fit it to an existing epic: **Tech Debt (TD)**, **Monetization (MO)**, **UX (UX)**,
**Administration (AD)** — read each epic's header for its scope. If none fits, **stop and ask**:
propose the epic's name, its id prefix, and a one-line reason no existing epic fits.
Write nothing until the founder says yes. A new epic is a `## Epic: <Name>` section with the
same table header, placed before the done ledger; also add it to the epic list at the top.

## 5. Write the row

Same table as the epic: `| # | Item | Value | Trade-off | Implementation |`.

- **#**: highest existing id with that prefix + 1 (count struck-through and done ones too).
- **Item**: `**Short title** (founder YYYY-MM-DD): <story sentence>`.
- **Value**: the outcome from the "so that", made concrete.
- **Trade-off**: required. Never "—" or "None". Name the **cost** (time, money, model
  spend, complexity), **what we give up or risk** (privacy, quality, a D-n rule), and the
  **alternative not chosen** if one came up. If you can't name a real one, ask the founder;
  don't invent one.
- **Implementation**: first the links, only the parts that apply:
  `Depends on: DEC-2, TD-1 · Blocks: UX-12 · Related: UX-25.` Then `Not designed.`
  (or the agreed approach, if one exists), then `Done when:` and the checks, separated by `; `.
- Keep it on one line (it is a table row); no `|` inside cells.
- Put it at the **bottom** of the epic's table. Priority order is the founder's call; say
  where it went so they can move it.

## 6. Report and commit

Show the founder the row (and any DEC row you changed), then commit **only**
`docs/backlog.md` locally: `Backlog: add UX-28 <short title>`. Do not push.
