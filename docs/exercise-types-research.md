# Exercise types: research (UX-32)

Which exercise types help a reader keep a word that RetAIn does not have yet, and how good is
the evidence for each? Done 2026-12-05 by two parallel research passes (one on the learning
science, one on the formats products and exams actually ship). Five key sources were then
checked by me at the source, and every claim about RetAIn was checked against the code and the
founder's own practice data. **Research only: nothing here is decided.**

Already covered elsewhere, not redone: docs/poc2-transform.md §10 (who ships AI-graded
sentences; evidence on fill-in vs sentence writing). PRD Horizon 3 already parks cloze inside
your own reads, micro-production prompts and an AI conversation partner.

Evidence labels (as in docs/points-research.md): **meta-analysis**; **causal** = a randomized or
controlled study; **observational**; **lab** = memory experiments, usually first-language word
lists; **inferred** = our reasoning; **unverified** = secondary sources or search snippets only.
**✔ checked** = I re-read the number at the source on 2026-12-05.

Two terms used throughout:
- **Receptive / productive.** Receptive = recognising or understanding the word when you meet
  it; productive = producing it yourself. Recall (you supply the answer) is harder than
  recognition (you pick it from options), and builds more.
- **Collocation.** The words a word habitually goes with: you *face* adversity, you don't *get
  into* it; *conducive to*, not *conducive for*.

---

## Answer first

RetAIn trains three things well: **writing the word** (fill-in, hangman), **recalling its
meaning** (explain it) and **using it in one sentence** (use it, judged for collocation and
register). What it fundamentally lacks, by strength of evidence:

1. **Collocation practice** as its own exercise. Strongest evidence of anything here (meta-analysis,
   N = 3,859), the main error type of advanced learners, and **no consumer app ships one**. The
   founder's own data points the same way: 16 of the 23 sentence problems about the word itself
   were about what it combines with, not what it means (§4).
2. **Retrieval inside the reading.** Asking "which meaning?" before revealing it is the most
   effective kind of reading gloss (meta-analysis, N = 3,802). RetAIn's tap-to-reveal is the
   weakest kind. This is the only gap that sits in the part of RetAIn nobody else has.
3. **Several words in one short text.** Writing one paragraph with three of your words beat one
   sentence per word in a 42-study meta-analysis (+21% vs +11.5% on delayed tests).
4. **A word's other meanings.** The last part of a word learners acquire (n = 314), and learning a
   second meaning is as hard as learning a new word. RetAIn's judge accepts any meaning but never
   asks for another one.
5. **The sound of the word.** 8–9 of the products checked test it; evidence for vocabulary
   retention is moderate in the lab and weak for second-language learners.

Two schedule findings that aren't exercise types: bringing a missed word back **within the same
session** until it's right, and spacing gaps **past 30 days** (both strong evidence).

Weak or risky: judging right/wrong sentences (evidence suggests the wrong ones stick), drilling
two new near-synonyms together (interference), word families (gap well documented, but no adult
intervention evidence), keyword mnemonics, semantic maps, timed rounds.

---

## 1. What the products do

**24 products, 5 exams, 2 teaching sources checked; 35 distinct formats found.** Sentino could
not be found. Quizlet's and Memrise's help pages returned 403 (their formats rest on search
snippets, unverified). Nobody installed anything, so the quality of each format is untested.

Formats in **3 or more sources** that RetAIn has no scored version of:

| Format | Sources | Trains | Needs a model? |
|---|---|---|---|
| Self-rated flashcard (reveal, rate yourself) | 12: Anki, Quizlet, Babbel, Busuu, LingQ, Readlang, Magoosh, Knudge, Atlas, Mochi, Langua, WordUp | meaning recall | no |
| Say it aloud, pronunciation scored | 9: Babbel, Duolingo, Lingvist, Speak, Praktika, Memrise, Drops, Langua, LingQ | sound | speech recognition |
| Pick the meaning (multiple choice) | 8: Vocabulary.com, Magoosh, Quizlet, LingQ, Duolingo, Membean, Babbel, Memrise (unverified) | meaning, recognition | for distractors |
| Listen and type (dictation) | 8: Vocabulary.com, LingQ, Busuu, Clozemaster, Duolingo, Duolingo English Test, Memrise (unverified), TeachingEnglish | sound ↔ spelling | no (text-to-speech) |
| Match pairs (often timed) | 7: Duolingo, Quizlet, LingQ, Atlas, Drops, TeachingEnglish | meaning, speed | no |
| Pick the word for the gap (multiple choice) | 6: Vocabulary.com, Clozemaster, Duolingo, LingQ, Cambridge C1, C2 | meaning, collocation | for distractors |
| Timed speed round | 5: Memrise, Duolingo, Quizlet, Duolingo English Test | speed | no |
| Picture-based | 5: Vocabulary.com, Membean, Anki, Duolingo, Drops | meaning | no |
| Pick the meaning of a word **in its sentence** | 4: Vocabulary.com (incl. a version for words with several meanings), Duolingo, Atlas, Readlang | meaning in context, other meanings | for sentences |
| Unscramble / build a sentence | 3: LingQ, TOEFL, TeachingEnglish | grammar pattern | no |
| Collocation tasks | 3: TeachingEnglish, Cambridge C1/C2 Part 1, Duolingo English Test | collocation | for items |

Just under 3: synonym/antonym choice (Vocabulary.com, Atlas), word formation ("make the noun from
this verb": Cambridge C1/C2 Part 3), odd one out (Drops, TeachingEnglish).

**What sources aimed at advanced learners test.** The Cambridge C1/C2 "Use of English" paper is
the clearest statement of what advanced vocabulary knowledge means: a multiple-choice gap that
tests collocations, fixed phrases and "shades of meaning"; word formation; and rewriting a
sentence around a key word (unverified wording: the handbook PDF is over 10 MB and couldn't be
fetched; an unofficial copy and Cambridge's teacher guides match). The Duolingo English Test
tests "subtle differences in meaning" and collocations. In all of them the format is a **choice
between near-alternatives in a gap**. RetAIn asks the reader to *produce* the word; it never asks
them to *reject* the near-miss.

**Collocation is the advanced emphasis everywhere** (Cambridge, IELTS's scoring criteria, the
Duolingo English Test, a whole TeachingEnglish article on advanced collocation), **and no
consumer app ships a collocation exercise.** Apps test it only inside a multiple-choice gap.
**No app ships a "which sentence uses the word wrongly?" item.**

**AI-era formats.** Langua weaves your saved words into AI chats and AI stories (App Store page).
ReadUnbound is the only other product with AI-graded sentences. Memrise **removed** its AI
conversation features in May 2026 as "out of date" and "too buggy" ([blog](https://www.memrise.com/blog/changes-to-the-memrise-app)).
RetAIn's sentence judge (meaning, collocation, register, connotation) is rarer than most of what
it lacks.

Sources: [Vocabulary.com question types](https://www.vocabulary.com/help/the-basics/question-types-and-modes/) ·
[Membean cloze](https://support.membean.com/support/solutions/articles/219185-cloze-fill-in-the-blank-questions) ·
[Clozemaster](https://docs.clozemaster.com/category/38-playing-clozemaster) ·
[Anki note types](https://docs.ankiweb.net/getting-started.html) ·
[Duolingo English course](https://blog.duolingo.com/how-duolingo-teaches-english/), [practice hub](https://blog.duolingo.com/guide-to-duolingo-practice-hub/), [speaking](https://blog.duolingo.com/covering-all-the-bases-duolingos-approach-to-speaking-skills/) ·
[Babbel review](https://support.babbel.com/hc/en-us/articles/205600228-Review) ·
[Busuu review](https://help.busuu.com/hc/en-us/articles/16941990776593-How-can-I-review-my-vocabulary) ·
[Lingvist](https://lingvist.com/blog/learn-with-lingvist-in-three-easy-steps/) ·
[Drops quiz mode](https://languagedrops.com/blog/introducing-quiz-mode-drops) ·
[LingQ review](https://www.lingq.com/blog/reviewing-vocabulary/) ·
[Elevate](https://themindcompany.com/apps/elevate) ·
[Langua](https://apps.apple.com/us/app/langua-ai-language-learning/id6737520234) ·
[Praktika](https://intercom.help/praktika-ai/en/articles/10707916-learning-process) ·
[Cambridge C1 format](https://www.cambridgeenglish.org/exams-and-tests/qualifications/advanced/format/), [C2 format](https://www.cambridgeenglish.org/exams-and-tests/qualifications/proficiency/format/) ·
[Duolingo English Test reading](https://blog.englishtest.duolingo.com/how-does-the-duolingo-english-test-measure-reading/) ·
[TeachingEnglish: collocation with advanced levels](https://www.teachingenglish.org.uk/collocation-advanced-levels-2-classroom-activities), [dictation](https://www.teachingenglish.org.uk/professional-development/teachers/knowing-subject/using-dictation).

---

## 2. What the evidence says

Almost all second-language evidence comes from intermediate Japanese, Chinese or Iranian
learners of English; **none is specific to C1 readers**. Where a finding comes from children,
beginners in an unfamiliar language, or first-language lab lists, it is flagged.

**The map: what it means to know a word.** Nation's framework, the standard map in vocabulary
research: 9 parts, each receptive and productive (18 aspects) ([Nation, *Learning Vocabulary in
Another Language*](https://resolve.cambridge.org/core/books/abs/learning-vocabulary-in-another-language/knowing-a-word/11C16210DBC513BC703EB530D52803C5)):
- **Form:** spoken form, written form, word parts (prefixes, suffixes, stems).
- **Meaning:** form ↔ meaning link, concept and what it can refer to (incl. its other meanings),
  associations (synonyms, opposites, related words).
- **Use:** grammatical patterns, collocations, constraints on use (register, frequency).

**Order of acquisition** (n = 314 learners of English, observational; [González-Fernández 2025](https://eprints.whiterose.ac.uk/214823/), ✔ checked):
recognition comes before recall in every part; the order ran collocation recognition → other
meanings recognition → derived forms recognition → collocation recall → form recall → derived
form recall → **other meanings recall, last**.

**Nation's four strands** ([Nation 2007](https://core.ac.uk/download/357330216.pdf)): a course
should balance meaning-focused input (RetAIn: reading), meaning-focused output (RetAIn: one
sentence at a time), language-focused learning (RetAIn: the exercises) and **fluency** (very
familiar material, faster; RetAIn: none).

### Per candidate

**a. Collocation practice. Strong (meta-analysis).**
- 17 studies, 64 samples, N = 3,859: collocation instruction d = 1.415 (95% CI 1.19–1.64);
  explicit beat implicit; longer programmes did not beat shorter ones ([Li & Lei, IRAL](https://doi.org/10.1515/iral-2021-0218); ✔ checked via the abstract in search results; moderators unverified).
  d = 1.4 is unusually large and the studies vary in quality.
- **Format matters.** Matching jumbled halves ("heavy + rain") left wrong pairings in memory
  despite feedback; working with whole, correct phrases did better (4 trials, n = 135, causal;
  [Boers et al. 2014](https://ir.lib.uwo.ca/edupub/92); replicated [2017](https://doi.org/10.1177/1362168816683118)).
  The authors recommend methods that avoid errors ([Boers & Webb 2018](https://doi.org/10.1017/S0261444817000301)).
- Why it matters at advanced level: advanced learners' errors cluster in verb–noun collocations
  ([Nesselhauf 2003](https://doi.org/10.1093/applin/24.2.223)); collocation accuracy was the
  strongest predictor of judged lexical proficiency (Crossley et al. 2015, via Boers & Webb).

**b. Retrieval inside reading. Strong (meta-analysis).**
- 42 studies, 359 effects, N = 3,802: glossed reading 45.3% / 33.4% learned (immediate / delayed)
  vs 26.6% / 19.8% unglossed. **Multiple-choice glosses (the reader picks the meaning) were the
  most effective; in-text glosses and glossaries the least.** First-language glosses beat English
  ones ([Yanagisawa, Webb & Uchihara 2020](https://www.cambridge.org/core/journals/studies-in-second-language-acquisition/article/how-do-different-forms-of-glossing-contribute-to-l2-vocabulary-learning-from-reading/38124150D59DF3039EE1FF5AE88FE922); ✔ checked).
- Guessing before seeing the answer, then getting feedback, beat just reading the answer
  (lab, first-language adults learning rare words; [Potts & Shanks 2014](https://doi.org/10.1037/a0033194)).

**c. Several words in one text. Moderate to strong (meta-regression).**
- 42 studies, N = 4,628 ([Yanagisawa & Webb 2022, "ILH Plus"](https://doi.org/10.1017/S0272263121000577); ✔ checked). Extra learning gain over no evaluation:

  | Task | Immediate | Delayed |
  |---|---|---|
  | One sentence per word (like "use it") | +15.3% | +11.5% |
  | One text using all target words | **+23.3%** | **+21.0%** |

- Primary studies disagree: Zou (2017) found the text better, Kim (2008) found no difference.

**d. A word's other meanings. Moderate.**
- Learning a second meaning of a familiar word: no difference in learning chances from a new word's
  first meaning (n = 36 + 30 controls, causal; [González-Fernández & Webb 2024](https://doi.org/10.1017/S0272263124000317); ✔ checked). Other meanings don't come free.
- Other-meanings recall is the last aspect acquired (n = 314, above).
- Specific "which sense is this?" drills have little direct evidence. Teaching the core literal
  sense helped learners work out figurative ones ([Verspoor & Lowie 2003](https://benjamins.com/online/ebop/publications/32960); n unverified).

**e. Spoken form. Moderate (lab), weak (second language).**
- Saying a word aloud improves memory for it: g = 0.37 on recognition (meta-analysis of lab
  studies, Fawcett 2013, via [a citing paper](https://pmc.ncbi.nlm.nih.gov/articles/PMC4886847)); no effect on free recall in an update.
- Second language: words said aloud were remembered better at 1 and 2 weeks ([Icht & Mama](https://doi.org/10.1177/1362168819883894); beginners in Esperanto; n unverified).
- Spoken activities gave ~10% lower gains than written ones (not significant; ILH Plus).

**f. Successive relearning and spacing. Strong (meta-analysis).**
- 48 experiments, N = 3,411: spacing has a medium-to-large effect; expanding and equal gaps are
  equivalent; short gaps match long ones on immediate tests but lose on delayed tests ([Kim & Webb 2022](https://doi.org/10.1111/lang.12479)).
- 5–7 retrievals within a session beat 1–3 when tested more than 2 weeks later (n = 98; [Nakata 2017](https://www.cambridge.org/core/journals/studies-in-second-language-acquisition/article/does-repeated-practice-make-perfect-the-effects-of-withinsession-repeated-retrieval-on-second-language-vocabulary-learning/F14BA8A576CD2563D14CEA46E35D842E)).
- Relearn each item until correct in every session ([Rawson & Dunlosky 2022](https://doi.org/10.1177/09637214221100484)).
- Gaps of 56 days beat 14 days over 9 years (4 people, 300 words; [Bahrick et al. 1993](https://digitalcommons.fiu.edu/psychology_fac/50)).

**g. Recognition (multiple choice) vs recall. Strong that recall builds more.**
- Productive practice gave larger gains on most aspects; receptive won only on receptive meaning
  ([Webb 2009](https://doi.org/10.1177/0033688209343854)). Recall formats were better for spelling (n = 64, beginners in Swahili; [Nakata 2016](https://www.degruyterbrill.com/document/doi/10.1515/iral-2015-0022/html)).
- RetAIn is already recall-heavy, the right side of the evidence. Recognition is a first step
  for new words, not a replacement.

**h. Near-synonym and connotation contrast. Mixed.**
- Words with an already-known synonym were learned better (n = 84; [Webb 2007](https://nflrc.hawaii.edu/rfl/item-detail/144)).
- Learning related new words together caused more mix-ups; 6 earlier studies found harm from
  grouping related words, 4 found benefit (n = 133; [Nakata & Suzuki 2019](https://www.cambridge.org/core/journals/studies-in-second-language-acquisition/article/effects-of-massing-and-spacing-on-the-learning-of-semantically-related-and-unrelated-words/F58BA8D70385603B9C42E408BFCB8A10)).
- → Contrasting a new word with a word the reader **already knows** looks safe; drilling two new
  near-synonyms together risks interference (inferred from the two).

**i. Judging right vs wrong uses. No direct evidence; indirect risk.** No study found that
judging correct/incorrect sentences builds vocabulary. Boers' matching studies (a) show wrong
pairings stick despite feedback. Note: the "evaluation" that predicts learning in the Involvement
Load Hypothesis means *choosing which word or meaning fits a context*, not spotting errors.

**j. Word parts and word families. Weak for adults; gap well documented.**
- Learners typically produced 2–3 of a word's 4 forms (noun, verb, adjective, adverb) (n = 106,
  observational; [Schmitt & Zimmerman 2002](https://peeref.com/works/72935902)).
- Intervention evidence is from children in their first language ([Bowers, Kirby & Deacon 2010](https://readingrockets.org/resources/resource-library/effects-morphological-instruction-literacy-skills-systematic-review), 22 studies): may not transfer.

**k. Weak or poor fit for RetAIn:**
- **Keyword mnemonic and imagery:** d ≈ 0.5 overall but mostly not second-language studies
  ([Donoghue & Hattie 2021](https://doi.org/10.3389/feduc.2021.581216)); keyword memories fade faster
  long-term ([Wang, Thomas & Ouellette 1992](https://stars.library.ucf.edu/facultybib1990/601)); built
  for beginners and concrete nouns, not abstract C1 words.
- **First-language translation:** helps meaning, but the advantage often disappears by the
  delayed test (n = 74 teenagers; [Gyllstad et al. 2023](https://lup.lub.lu.se/record/d35184bc-c29d-4bdd-8828-971b0d22dd42)); comparing collocations with your first language helped in [Laufer & Girsai 2008](https://doi.org/10.1093/applin/amn018). RetAIn is English only (D78).
- **Timed / fluency rounds:** retrieval gets faster, but it didn't transfer to reading or writing
  quality ([Snellings et al.](https://www.cambridge.org/core/journals/applied-psycholinguistics/article/abs/effect-of-enhanced-lexical-retrieval-on-second-language-writing-a-classroom-experiment/B8405BE252749786A3A4DD30DF16C9B5); [Fukkink et al. 2005](https://dare.uva.nl/id/f1b882e9-0170-475e-ae42-1e112abfef57)).
- **Semantic maps / word association:** single small studies (n = 48; [Radwan & Rikala-Boyer 2011](https://www.cuhk.edu.hk/ajelt/vol21/abstract/a01.pdf)).
- **Interleaving:** evidence is about learning categories; the authors advise caution for words
  ([Brunmair & Richter 2019](https://pubmed.ncbi.nlm.nih.gov/31556629/)).

---

## 3. Gap map

Nation's parts × what RetAIn does today (checked 2026-12-05) × what would add it.
**Tested** = a scored exercise; **exposure** = shown, never tested.

| Part of knowing a word | Receptive today | Productive today | Candidate (§5) |
|---|---|---|---|
| Spoken form | exposure: speak button on the card, film clips | — | E |
| Written form | reader; lookalike hint in fill-in (pick from 4) | **tested**: fill-in, hangman | — |
| Word parts | — | — | G |
| Form ↔ meaning | **tested**: explain it | **tested**: fill-in (meaning as cue), hangman | — |
| Other meanings | judge accepts any meaning (D67) | — | B, D |
| Associations (synonyms, near-misses) | — | — | H |
| Grammatical patterns | — | **tested**, only in what the user writes (D68) | A, C |
| Collocations | — | **tested**, only in what the user writes | A |
| Register, frequency | exposure: frequency dots on the card | **tested**, only in what the user writes | A, H |

Fluency (speed): nothing. Output longer than a sentence: nothing.

---

## 4. What RetAIn has today (checked 2026-12-05)

From the code (`src/service/practice.py`, `ios/RetAIn/App/`, `Shared/UI/WordCardView.swift`):
- **Fill in the word:** a bank sentence with the word blanked, the meaning shown as the cue,
  letter count visible; code checks it, any form of the word counts (D58); a wrong answer can be
  retried. **Hint:** the word among 3 lookalike spellings (`prompts/exercises/lookalikes.md`),
  the only multiple-choice step in the app.
- **Use it or explain it (D78):** the word alone; a sentence goes to the sentence judge
  (meaning, collocation, register, connotation, the word's own patterns), an explanation to the
  meaning judge.
- **Hangman:** the word from its meaning, 6 lives.
- **Schedule:** boxes with gaps of 1, 3, 7, 14, 30 days (`GAPS`); any miss → box 0, due
  tomorrow. A word answered in an exercise isn't offered in that exercise again the same day
  (`_open_for`), so a miss isn't retried until it's right; another exercise may still pick it up.
- **Word card:** meanings, examples, IPA, a speak button (the phone's text-to-speech),
  frequency, note, See it in action, GIFs. **No synonyms, collocations or word family.**

**The founder's own results** (all his practice to date; n is small, one learner):
- Fill-in: 132 of 159 right (83%). Hangman: 37 of 44 won (84%).
- Sentences: **62 written; 37 natural, 12 could be better, 13 wrong.** I sorted the 25
  non-natural verdicts by the judge's reason (my labels, one rater, inferred):

  | Problem | Count | Examples |
  |---|---|---|
  | What it combines with (collocation) | 9 | *get into* adversity, *impalpable* scents, a *jubilant* event |
  | The word's grammar pattern (preposition, countability, part of speech) | 7 | *conducive for*, *privation from*, *lackluster* as a noun |
  | Meaning, nuance or connotation | 7 | *uncouth* = clumsy, *levity* as a trait |
  | Not about the word | 2 | a tense elsewhere, a misspelt name |

  So **16 of the 23 problems with the word itself were about how it's used, not what it
  means**, and only the sentence exercise can see them. Caveat: before D78 the meaning was on
  screen while writing, so meaning errors are likely under-counted.

---

## 5. Candidates for RetAIn

Scored against what RetAIn already decided: advanced readers, own open list, **never teach wrong
usage** (an awkward collocation shown as fine is worse than nothing), **every model step has an
eval (D55)**, English only (D78), the PoC 1 lesson that effort hurts habit. Build size is my
rough guess. **Not ranked as a decision.**

**A. Collocation exercise.** **Parked 2026-12-05 (founder: "doesn't add a ton of value"; the
sentence exercise already catches these errors) → PRD Horizon 3, with the UX walked through.**
Evidence: strong. Adds: collocations and patterns as a *tested*
skill, including receptive. Fit: the founder's main error type (§4); no consumer app has it;
advanced exams centre on it. Shape, to respect Boers and our "no wrong usage" bar: **whole,
correct phrases only**, e.g. "*___ adversity*" → type or pick the verb (*face*), where the wrong
options are never shown as plausible pairs, or the correct pairing is always shown last.
Risk: where collocation data comes from. A model writing "typical partners" is a new model step
needing an eval (D55) and is exactly the kind of output that can teach a wrong pairing; a corpus
source would need research (not done). Build: medium.

**B. "Which meaning?" in the reader.** **Parked 2026-12-05 (founder) → PRD Horizon 3.** Found
while designing: the transform doesn't record which meaning it placed (29 of the founder's 40
words have 2+ meanings), so the right option needs a model step + eval. Evidence: strong (the best kind of reading gloss). Adds:
meaning retrieval in context, other meanings. Fit: **the only candidate inside the part of RetAIn
nobody else has**; distractors can come from code (the word's other card meanings, or the
meanings of the reader's other saved words), so possibly no model step. Risk: it interrupts
reading, which is the core experience; tap-to-reveal today shows the original sentence. Build:
medium (reader script, events, stats).

**C. Three words, one paragraph.** **Parked 2026-12-05 (founder) → PRD Horizon 3.** Evidence: moderate to strong. Adds: longer output, patterns
and collocations under more load. Fit: extends "use it"; the sentence judge exists, but judging
three words in one text is a new eval. Risk: the heaviest writing task on a phone; the PoC 1
habit lesson. Build: small to medium.

**D. "Which meaning is it here?" exercise.** Evidence: moderate (the difficulty is well
documented; the drill less so). Adds: other meanings, the last aspect acquired. Fit: Wiktionary
senses are already stored per word; needs one sentence per sense (a model step + eval; today's
bank is per word, not per sense). Only matters for words with 2+ meanings. Build: medium.

**E. Hear it, type it.** Evidence: moderate (lab) / weak (second language). Adds: spoken form.
Fit: the card already speaks the word, so listen-and-type needs no model and no server change;
"say it aloud, scored" would need speech recognition (not researched; Apple's docs not checked).
Risk: RetAIn is about reading; sound may matter less to this user. Build: small (listen and type).

**F. Schedule changes (not an exercise).** Evidence: strong. (1) A missed word comes back later
in the same session until it's right; (2) gaps beyond 30 days (e.g. 60, 120) before a word is
left alone. Fit: touches D66's single list and the Mark retained flow. Build: small, but a
product decision.

**G. Word family / word formation** (Cambridge Part 3: *privation* → *deprive*?). Evidence: weak
for adults. Adds: word parts. Fit: Wiktionary inflections are stored (`dictionary.inflections`);
derived forms are not (inferred, not checked). Build: medium.

**H. Near-synonym contrast against a word you know** (*rapacity* vs *greed*). Evidence: mixed;
safe only against a known word. Adds: associations, connotation. Fit: could be a line on the word
card rather than an exercise; model-written, so needs an eval. Build: small to medium.

**Not recommended for RetAIn on this evidence:** right/wrong judgment items (wrong forms stick;
against our bar), keyword mnemonics, semantic maps, translation (D78), timed rounds and match
pairs (fun, no evidence of transfer; possibly a later game, like hangman), picture items
(abstract words).

---

## 6. Open questions (founder)

- **Reading or practice?** Should retrieval move into the reader (B), which changes the core
  reading experience, or stay in Practice?
- **Collocations (A):** worth a research pass on where collocation data would come from (a
  model with an eval, or a corpus) before deciding?
- **Writing load (C):** is one paragraph with three words too heavy for a phone habit?
- **Sound (E):** in scope for a reading app, or not?
- **Schedule (F):** should a missed word come back in the same session, and should gaps go past
  30 days?
- **Your own errors:** does §4's split (use over meaning) match how your words feel to you?
