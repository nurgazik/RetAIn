# Eval: word anatomy

**Tests:** the WORD ANATOMY step in save-a-word (PRD D103, backlog UX-38): given Etymikon's parts for a word, line them
up with the English spelling, gloss each in one or two words, write a *literally …* line, or answer none. Required by
PRD D55. Not tested against Jev (D54): the step writes text, not a yes/no. Code: `src/evals/anatomy.py`.

```mermaid
flowchart TD
    S[("Test set: 65 of the founder's words, frozen Etymikon facts + the card meaning<br/>data/evals/golden/anatomy.json<br/>22 English parts · 28 Latin/Greek · 15 show nothing (5 of them 'either')")] --> RUN
    REG["Candidate from the model list"] --> RUN
    RUN["Candidate answers with production's prompt and message<br/>(prompts/anatomy.md, service.anatomy.message)<br/>python src/evals anatomy judge &lt;model&gt;"] --> CODE
    CODE["Code: parts spell the word? kinds valid?<br/>right show-or-nothing call · exact split · gloss matches"] --> PK
    PK["Blind packet: every shown answer, no model names<br/>python src/evals anatomy export &lt;runs&gt;"] --> GR
    GR["Grader: good? misleading?<br/>(a fresh Claude Code agent)<br/>python src/evals anatomy import &lt;folder&gt; &lt;grader&gt;"] --> SC
    SC["Scored: good shows · misleading · failed · $ and s per word<br/>python src/evals anatomy report"] --> P{"Founder picks"}
```

## Result (2026-12-18, one run each unless noted)

| Model | Good shows (of 65) | Misleading | Failed | $ / 1,000 words | p50 |
|---|---|---|---|---|---|
| **DeepSeek v4.1 Flash** (chosen, D103) | 46 | 2 | 0 | 0.10 | 0.7 s |
| Gemini 3.1 Flash-Lite | 32 | 2 | 2 | 0.25 | 1.0 s |
| Gemma 4 26B | 20 | 5 | 5 | 0.05 | 0.5 s |
| GPT-5.4 nano | not graded | | 17 | 0.20 | 0.7 s |

DeepSeek over 4 runs: right show-or-nothing call 49–52 of 65. Under the final rule ("facts first, corrected only when
certain"): 43 good of 56 shown, 3 misleading (supplant, capitulate, ambivalence). Cut-offs (D103): ≥ 40 good,
≤ 3 misleading, ≤ 3 failed. Spend: $0.06.
