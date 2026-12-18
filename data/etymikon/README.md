# Etymikon data (word anatomy, UX-38)

Third-party facts for how English words are built: parts (prefixes, roots, suffixes) and the Latin or Greek words
a borrowing was assembled from, each root with its Wiktionary gloss. Used as the input to the word-anatomy step
(backlog UX-38); the model never recalls etymology on its own.

- **Source:** github.com/jjm4000/etymikon, `extension/data/`, commit `b6663ea4c68b6e9c943bd419376ae18912e567ad`
  (downloaded 2026-12-18). Built by its author from kaikki.org's English, Latin and Ancient Greek Wiktionary extracts.
- **Licence:** CC BY-SA 4.0 (see `DATA-LICENSE.md`, copied from the source). Anything we derive and show in the app is
  CC BY-SA too, as with Wiktionary; credit in-app before anyone else installs (backlog AD-9).
- **Files** (the JSON is gitignored, 24 MB; re-download from the commit above):
  - `words.json`: `{"v":1,"words":{word: {...}}}`. `morphs`: English parts, each `{"f": form, "r": root key}` or
    `{"f": form, "w": word}`. `org`: the source word a borrowing came from, `{"l": lemma, "lang": "la"|"grc"|…,
    "parts": [{"f", "r", "g"?}]}`, or `{"f", "gloss", "lang"}` when it has no parts. `fr`: frequency rank.
  - `roots.json`: `{"roots":{key: {"form", "gloss", "kind": prefix|root|suffix|…, "lang", "src"?}}}`, keys like
    `la:animus`, `en:-able`.
  - sha256: `words.json` 3f970d425ac07ca88220949f2d4614536aeffbb45dedf27032130e65fb8bc757,
    `roots.json` 8d880d1ae0c51a918f62c815515cf92734338ea266b35d70923e8b3d1dfc313f.
- **Coverage, measured 2026-12-18 on the founder's 271 words:** 74 English splits, 112 Latin/Greek with parts
  (101 Latin, 10 Greek, 1 French), 59 origin only, 9 nothing, 17 not in it (e.g. aplomb, flout, eschew).
