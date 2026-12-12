# Discover deck: which words are worth showing, and with which meaning

The reader: an **advanced ESL speaker** (C1–C2, e.g. a Russian speaker living in Canada) who reads news, essays,
long-form articles and novels in English and wants their English to sound as eloquent as their mother tongue.
The deck shows them one word at a time, with one meaning; they swipe to keep it. A word is worth showing if
**this reader would plausibly meet it in general reading and gain from owning it**: precise, expressive,
idiomatic vocabulary.

## Output per word

- `verdict`: `keep` or `drop`
- `reason`: `keep` when kept; otherwise exactly one of the drop reasons below
- `meaning`: the number of the listed meaning the card should show: the one an educated reader most likely means
  when they meet the word in general reading (catty → 2 "with subtle hostility", plait → 2 "a braid",
  picayune → 4 "petty, trivial"). Usually 1. For a dropped word, put 1.

## Drop reasons

- `technical`: jargon of a field that general readers rarely meet (medicine, chemistry, biology, law, engineering,
  computing, finance internals): platelet, biphenyl, axonal. Exception: a field word that has entered general use,
  often with a figurative sense, is `keep` (catalyst, osmosis, quarantine).
- `species`: a named plant, animal, fish, mineral, food variety, breed: zander, artemisia, beluga.
- `brand`: a trademark, company, product, place or people-of-a-place used as a word: bugatti, copacabana, yugoslav.
- `loanword`: a foreign word not settled into general English: jefe, bhai, bijou. (Settled ones like ennui,
  zeitgeist, schadenfreude are `keep`.)
- `derivative`: transparent from a more common word the reader knows, adding nothing to learn: grandly,
  northwestward, rehire, metalworker, busyness; and inflected forms (briefed, swept, rooting). Not derivative if the
  meaning shifted from its base (disinterested, latterly). An adverb or noun formed from a worth-learning word
  (nonchalantly from nonchalant) is `derivative`: the deck shows the base word instead.
- `basic`: an advanced reader surely knows it already: cheerful, backyard, kale, sniff, footwear, bazooka.
- `obscure`: so rare or narrow that a general reader would almost never meet it, though not technical:
  charterhouse, musicale, blueline, fife, legate. Little-known peoples and historical terms belong here.
- `offensive`: a slur, vulgarity, or a word mainly used to demean.

## How to judge

- Judge the word by the meaning you pick (the everyday one), not just by meaning 1. A misleading first meaning is
  never a reason to drop: pick the right meaning instead.
- `basic` vs `keep`: if a typical educated native speaker uses it without thinking (gloom, snug, empathy), it is
  `basic` for a C1–C2 reader *unless* its usage is subtle (connotation, collocation, register) in a way learners
  often get wrong. Lean `keep` for words with nuance (sassy, scandalous, grungy, crafty), `basic` for plain concrete
  words (vapor, squeak, carport, eardrum).
- When in doubt between `keep` and a drop, ask: "would a thoughtful reader be glad this card showed up?"
- Be consistent. The anchors file gives fixed answers. Match them.
