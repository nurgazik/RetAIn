# User flow: save a word → its word card

Decisions: PRD D48 (2026-09-27); synonyms D89 (2026-12-06), tappable with Add D92 (2026-12-06); preview before saving in the Words tab D94 (2026-12-06); save first, examples after the reply D95 (2026-12-08); misspellings corrected, the spelling check D96 (2026-12-10); word anatomy D103 (2026-12-18); Siri entry point D50 (2026-09-28); the user's note D59 (2026-10-26); rarity D61 (2026-10-29); delete D62 (2026-10-29). Research and spike numbers: `docs/content-sources.md`,
"Dictionary sources for word cards".

```mermaid
flowchart TD
    SH([Share sheet:<br/>one highlighted word]) --> A
    SI(["Siri: “Add a word to RetAIn”<br/>→ “Which word?”"]) --> A
    WA(["Words tab: Add field<br/>saves at once"]) --> A
    WL(["Words tab: search<br/>→ From the dictionary (GET /v1/dictionary)<br/>→ preview: meanings, rarity, example<br/>→ <b>Retain it</b> (D94)"]) --> A
    SY(["Word card: tap a similar word<br/>→ popover (GET /v1/lookup: meanings, rarity;<br/>POST /v1/lookup: writes its examples once)<br/>→ <b>Add to my words</b>, via = the card's word"]) --> A
    A([POST /v1/words]) --> B{Already in the<br/>shared list?}
    B -- yes --> Z([Return the saved card<br/>no model call, instant])
    B -- no --> C["Look up in Wiktionary<br/>(stored on our server;<br/>follows ran→run and spelling variants)"]
    C -- "found, but a misspelling<br/>(unincumbered, D96)" --> D
    C -- found --> D["<b>From Wiktionary</b><br/>meanings in Wiktionary order<br/>part of speech · labels<br/>pronunciation · audio<br/>synonyms per meaning (editor-written,<br/>most common first, 3 shown)"]
    D --> R([Save and reply<br/>~0.2 s, no examples yet])
    R --> E["<b>Model adds only</b>, after the reply (D95)<br/>2–3 modern examples per meaning<br/>a card opened first asks: POST /v1/lookup"]
    R --> AN["<b>Word anatomy</b>, after the reply (D103)<br/>Etymikon's parts (data) → DeepSeek lines them up with the spelling,<br/>a gloss under each, literally …; or none<br/>no parts in Etymikon: none, no model call"]
    AN --> S
    C -- not found --> F{"Spelling check (D96, below):<br/>Gemma + Jev at once"}
    F -- "both pick the same real word<br/>(aucpicious → auspicious)" --> D
    F -- "Gemma: a real word<br/>Wiktionary lacks" --> G["<b>Model writes everything</b><br/>meaning(s) · part of speech · examples<br/>badge: written by AI"]
    F -- "unknown, or no agreement" --> H["Save the word only<br/>flag: UNVERIFIED<br/>(user checks later; not used in rewrites)"]
    E --> R["Code: how common is it?<br/>wordfreq score of the word family → 4 bands (D90)<br/>(no model)"]
    G --> R
    R --> S[("Shared list<br/>next user gets it free")]
    S --> U[("User's word list")]
    H --> U
    U --> N["Card shown: <b>Add a note</b><br/>(optional, the user's own text;<br/>PATCH /v1/words/{id})"]
```

## Tested by

The spelling check: [eval-spelling.md](eval-spelling.md) (134 judged words; Gemma and Jev both run on it, D54).
The examples the model writes: no eval yet.
Word anatomy: [eval-word-anatomy.md](eval-word-anatomy.md) (65 of the founder's words; 5 models, D103).

## Rules the diagram encodes

- **Dictionary for facts, model for examples.** Definitions and pronunciation come from
  Wiktionary whenever it has the word; the model never rewrites them. The model always writes
  the examples, because only 62% of the founder's 235 words have a modern Wiktionary example,
  usually on the literal sense.
- **Three ways in, one server call.** Share sheet, Siri and the word list's Add field all
  send the same request. The share sheet and Siri share one rule for what counts as a word
  (`WordInput.normalize`: one word, up to 40 letters, lowercased, punctuation stripped).
- **Siri's spelling check is the unverified flag.** A misheard word usually isn't in the
  dictionary, so Siri says "check the spelling" and shows what it saved.
- **A corrected word is saved as the real word** (D96): rewrites, practice and search use the right spelling;
  `words.typed` keeps what was typed, and the card says "you typed “…”".
- **Model calls per new word:** none for a word in the shared list; one (examples, after the reply) for a
  Wiktionary word, plus one for its anatomy when Etymikon has its parts (D103); the spelling check's two (Gemma + Jev, at once) for a word Wiktionary lacks, plus one to
  write the card if Gemma calls it a real word.
- **Word anatomy: data for the facts, the model for the fit** (D103). Etymikon says what a word was made from; the
  model lines the parts up with today's spelling, glosses them in the sense that explains today's meaning, corrects
  the data only when certain, and says none when a split would mislead or teach nothing. Code double-checks: the
  parts must spell the word and gloss something. One call per headword, ever; most words without parts cost nothing.
- **Rarity is data, not a model.** Every card gets a band (Common … Rare; four since D90) from wordfreq's
  frequency of the word and its inflections, so a rare find like "agelast" says so at once.
- **Saving a deleted word again starts fresh** (D62): learning, no old note, a new schedule.
- **The note is the user's, and stays theirs.** It lives on their own word row, never on the
  shared card, and no model ever sees it. Saving the word again keeps it.
- **Unverified words stay private.** They never enter the shared list, so one user's typo
  cannot become everyone's entry.
- **Synonyms are the dictionary's, never the model's** (D89). Only the ones Wiktionary's editors
  wrote on a meaning; Thesaurus-page clusters are skipped as noise. Ranked by wordfreq, 3 shown as
  pills. A model-written card (word not in Wiktionary) has none.
- **Meaning order is Wiktionary's**, minus senses tagged archaic, obsolete, rare or dated.
  Picking the meaning the user intended (from the sentence it came from) is deferred.

## The spelling check (D96, live 2026-12-10)

The "Spelling check" box above, in detail. Orange = a model choosing; dashed grey = code;
blue = a model writing.

```mermaid
flowchart TD
    A([User adds a word]) --> W{"Code: in Wiktionary?<br/>(~0.2 s total, no model)"}
    W -- "yes, as typed<br/>(incl. accepted variants:<br/>belabor, colour)" --> OK["Save as typed<br/>Wiktionary card"]
    W -- "yes, but tagged a misspelling or archaic,<br/>or the main spelling is 10× more common<br/>(unincumbered)" --> FIX["Save as the real word<br/>card shows “you typed …”"]
    W -- no --> NM["Code: up to 5 real words<br/>within 2 letters (~30 ms)<br/>impervias → imperial, impervious, …"]
    NM --> G["Gemma 4 26B:<br/>which listed word did they mean?<br/>or “real” / “unknown”"]
    NM --> J["Jev: the same question<br/>+ how sure (0–1)"]
    G --> RULE{"Code: combine<br/>(both run at once;<br/>wait = Gemma's ~0.5–0.9 s)"}
    J --> RULE
    RULE -- "Gemma and Jev pick the same word,<br/>Jev ≥ 0.7 sure" --> FIX
    RULE -- "Gemma: “real”<br/>(job hugging)" --> AI["Save; Gemma writes the card<br/>badge: written by AI"]
    RULE -- "Gemma: “unknown”, or the two disagree,<br/>or Jev unsure" --> UV["Save as typed: UNVERIFIED<br/>“We couldn't find this word's meaning”<br/>no exercises, no rewrites"]
    OK --> EX["Examples written after the reply (D95)"]
    FIX --> EX

    classDef writer stroke:#2b6cb0,stroke-width:3px
    classDef gate stroke:#c05621,stroke-width:3px
    classDef code stroke:#718096,stroke-dasharray:4 3
    class G,J gate
    class AI,EX writer
    class W,NM,RULE code
```

- **Why both at once, not Jev first:** Gemma is needed for every word that gets this far, because only it can
  tell a new coinage from nonsense (Jev got 10/14 coinages, Gemma 13/14). Jev first would save no Gemma call,
  only add time; in parallel the wait is Gemma's alone (Jev answers in 0.1 s).
- **Why two models must agree to change a word:** a wrong correction teaches the wrong word, worse than
  Unverified. On the eval (134 words) agreement cut wrong corrections from 8 (Gemma alone) to 1, at the cost of
  leaving 8 of 78 typos Unverified instead of 1. See [eval-spelling.md](eval-spelling.md).
- **Cost:** ~$0.04 per 1,000 words that reach the models; Wiktionary words never do.
