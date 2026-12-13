# Visual design v2: research and direction

Research behind D100 (look and feel v2: calm and illustration-led). Done 2026-12-12 in one session: a review of
the current app, three research passes (admired text-centric apps; illustration and icon sources; who made
Balance's look and which libraries match it), Balance's own App Store screenshots, and a four-screen sketch the
founder approved. Labels as in the other research docs: **primary** (the company's or designer's own words, store
data), **secondary** (third-party write-up), **unverified** (not checked, or judged from a description).

---

## 1. The ask

Founder, 2026-12-12: the app is "a pretty text based application"; inspiration "maybe Vocabulary, Matter,
Proverbia"; "we will need a family of vector images", open source or a small payment. Then: Balance (meditation)
is "a perfect app for me that I think I was subconsciously referring to": "illustration led, but also beautiful
clean UI, spacing of elements, the story telling, flow". Drawings are "not humans but rather interesting concepts
that support the content that user is selecting". Proverbia is the founder's own app (2024): one serif family,
a warm monochrome palette, no illustrations.

## 2. What was wrong with the current UI (6 screens, simulator, 2026-12-12)

Practice tab, hangman, fill-in, the "+3 more done" checkpoint, Words, My Reads.

1. **Four type voices:** Caveat titles, heavy SF Pro Rounded, a serif for sentences, grey ALL-CAPS labels, plus
   a bright system green.
2. **No hierarchy:** every card, button and key has the same thick ink outline and 3D edge; before typing, Hint is
   the strongest thing on the fill-in screen.
3. **Mixed styles:** paper notebook + Duolingo-style press-down buttons + iOS 26's glassy tab bar (D70 was itself
   a blend of two mocked directions).
4. **The word isn't the hero:** in Words, the word is bold sans at body size.
5. **Rows instead of content:** My Reads is a list of "Test · 2026-12-12 · 1 word: linchpin".
6. **Space without composition:** the checkpoint screen fills its top third.

The point taken from this: "text-based" is not the problem (text is the product); undesigned text is.

## 3. Admired text-centric apps (6 apps)

| App | Where the beauty comes from | Illustration | Source |
|---|---|---|---|
| Vocabulary (Monkey Taps) — 4.76★, 226k ratings | One word per screen in a vertical feed over a **full-screen background the user picks**; cream with soft blue/red; themes and wallpapers are a product (onboarding picks one; Pro; "New themes and tons of new words!" in every release note) | Flat illustrations only in onboarding, empty states and a game-style map | itunes.apple.com/lookup?id=1084540807; screensdesign.com/apps/vocabulary-learn-words-daily (secondary) |
| I am (Monkey Taps) — 4.83★, 743k | Same pattern: a line over a theme | Backgrounds | itunes lookup id=874656917 |
| Matter | Serif reading font (Tiempos Text), six reading themes (Paper, Sepia, Dawn; Winter, Forest, True Black), paid "artisan" fonts | None found | apps.apple.com/…/id1501592184; getmatter.com/themes (primary) |
| Bear — 2017 Apple Design Award | A custom font (Bear Sans) "because Avenir can be fatiguing to read at smaller body text sizes"; ~30 themes in Pro | None in the core experience | blog.bear.app (primary) |
| Elevate — iPhone App of the Year 2014 | One plain typeface (DIN); "intentionally primitive" art; particle motion | Simple shapes | techtimes.com 2014; contra.com case study (secondary) |
| Duolingo — 2023 Apple Design Award | Illustration *is* the identity: a cast of characters and a shape grammar ("pointy shapes are off-brand"), made by an art team | Everywhere | developer.apple.com/design/awards/2023; blog.duolingo.com 2020 (primary) |

Synthesis: type, colour themes and one idea per screen carry 5 of the 6; Duolingo's look needs an art team and
characters (ruled out by D87). Themes are also how Matter, Bear and Vocabulary make money: relevant to M8,
not proposed. Caveat: the brief for this pass asked the agent to say so if illustration played a small role.

## 4. Balance (Elevate Labs)

**Store data** (iTunes lookup, 2026-12-12, primary): "Balance: Meditation & Sleep", seller Elevate Labs, LLC,
4.88★ from 120,912 ratings, released 2019-09-03. Its screenshots carry an "App of the Day" badge.

**What its 10 App Store screenshots show** (observed):
1. **One drawing grammar:** thin black ink line, one flat accent (teal), a soft pastel circle or blob behind the
   subject (peach, lavender, pale blue), lots of white. About half the drawings are anonymous people, half objects
   only (stacked stones, a target, moon over hills, an owl, an armchair with a cat, waves).
2. **Quiet surfaces:** flat white cards with a soft shadow, no outlines; one flat teal button per screen.
3. **One sans typeface**, light and bold mixed in a headline ("**Improve** your mental health").
4. **One idea per screen**: drawing, title, one line, Begin. Onboarding asks one question per screen with tinted
   option cards.
5. **Dark sleep screens** keep the same grammar.

**Who made it** (secondary unless marked): built in-house at Elevate Labs (Communication Arts, search snippet only).
A designer's self-published case study credits "Illustration: Karen Ko, Timo Kuilder"
(contra.com/p/XclUZlMv-balance-meditation-and-sleep-app). Recognition: Google Play's Best App of 2021 (primary:
themindcompany.com/apps/balance); no Apple Design Award or App Store Award found. **Typeface: not documented
anywhere found** (unverified guesses only).

**Why it fits RetAIn:** Balance's grammar maps onto the palette RetAIn already has: black line → ink blue
(#2B3A55), teal fill → highlighter (#F5CF4A), pastel blob → soft blue / peach / lavender / mint.

## 5. Where illustrations could come from

**Hand-drawn icon and mark sets** (licences read on each source's own page):

| Set | Licence (key clause) | Price | Fit |
|---|---|---|---|
| Oreo Doodle Icons (doodle.oreoui.com) | Free set MIT; Pro "can't be resold or shared" | 203 free; Pro +1,708 for $39–69 one-off | Wobbly pen line: fits the notebook look, **not** Balance's clean line |
| Khushmeen Doodle Icons (khushmeen.com/icons.html) | "CC0 … no attribution required" | Free | Same caveat |
| dddoodle (fffuel.co/dddoodle) | CC BY 4.0 (credit required) | Free | Circles, underlines, arrows around a word |
| Getillustrations Elemental Scribble | Standard licence covers "mobile apps"; no credit | $45.50 | Scribble marks |
| Phosphor (github.com/phosphor-icons) | MIT | Free | Duotone UI icons; SF Symbols already covers most needs |

**Closest to Balance's style** (judged from vendor descriptions, not previews: **unverified**):

| Set | Style | Licence | Price |
|---|---|---|---|
| Getillustrations "Doodle Wellness / Goodle" | "black ink outlines paired with a single, highly deliberate spot color accent", but "wobbly" | Standard: apps allowed, no attribution, no resale of files | $31.50–45.50 a pack (sale); all packs for a year $136.50 |
| Getillustrations "Hannah" | Outline + "bold customizable accent colors"; 300 pieces, many objects | same | same |
| Streamline (Brooklyn, UX Line) | Two colours, mostly people at desks | Pro: no credit; capped at 50 illustrations per project; no redrawing without premium | $19/month |
| Craftwork "Do it" | Outline with several accents, mostly people | Paid apps allowed; no sharing of files | $38 |

**Ruled out:** unDraw, Humaaans, Open Peeps, Blush, DrawKit (flat, people-led; unDraw reads as generic startup
art); Absurd Design (paid rights "terminate" when the membership ends).

**Custom:** Getillustrations Studio, "Spot illustration $120", $200 minimum, 10% off from 10
(studio.getillustrations.com/custom): ~15 pieces ≈ $1,600. Elsewhere: "$250 to $400 for a professional spot
illustration", "$50 to $100" for simple ones (manypixels.co, a vendor selling a competing subscription, so possibly
high). Get a written copyright assignment or licence covering the App Store; check whether a stock licence lets a
contractor receive the files.

**AI-generated:** the US Copyright Office (Part 2 report, 29 Jan 2025): "prompts alone do not provide sufficient
human control to make users of an AI system the authors" (copyright.gov/newsnet/2025/1060.html), so others could
copy the art; styles drift across a set. Recraft's free plan: images "owned by Recraft", not for commercial use.

**Assistant's view:** RetAIn's pieces are concepts from its own content (a fill-in gap, letter tiles, a bookshelf
for rarity); no stock set has them. Realistic route: about 12 commissioned pieces once the direction is final,
maybe with a stock pack for generic objects. Single-colour line art also suits the app technically: a template
image takes any tint (ink blue, highlighter, dark mode) from one file (Xcode behaviour from memory, not re-checked).

## 6. Direction (D100) and where it lives

- **Sketch:** four screens (Practice tab, a right answer in Fill in the word, Done for today, a word card) drawn in
  HTML and rendered with WebKit; on the founder's private build page,
  `https://rays-mac-mini.tailb493b3.ts.net:8443/design-sketch-20261212/` (tailnet only). The illustrations are the
  assistant's stand-ins in the target grammar.
- **Figma** (file "Incubator Projects - Personal", page RetAIn, section **"v2 direction · calm & illustrated"**,
  below "Claude's drafts"): colour collection "RetAIn v2 · Light" (22 variables), text styles "RetAIn v2/…" (20;
  Source Serif 4 stands in for New York, which Figma doesn't have), effect styles "RetAIn v2/Card · Floating ·
  Sheet", a Read-me card, and the **Illustrations** board with 8 components (Mixed practice, Fill in the word,
  Hangman, Use it or explain it, Done for today, Rarity · Uncommon, a small fill-in mark, the right-answer badge),
  every colour bound to the collection. **Not built:** the UI components and the four screens: the Starter plan
  allows 20 Figma MCP tool calls a month and they ran out mid-build (developers.figma.com/docs/figma-mcp-server/
  rate-limits-access: Starter "Up to 20 per month"; Professional Full/Dev seat "Up to 200 per day").
- **Open questions:** tab bar hidden during practice and on the end screen; Finish as the end screen's main
  button; rarity as an illustrated card (would amend D91); paper #FAF7F0 (was #F7F0DC); dark mode; the other three
  rarity drawings; "nearly" and "not this time" answer sheets; where the final illustrations come from.
