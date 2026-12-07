import XCTest
@testable import RetAIn

/// Word cards (D48): the API row decodes with its card, old widget caches still decode, the
/// reader finds the user's word from its printed form, and the widget link round-trips.
final class WordCardTests: XCTestCase {
    func testServerRowWithCardDecodes() throws {
        let json = """
        {"id": 4, "word": "ran", "pos": "verb", "definition": "To move quickly.", "status": "learning",
         "added": "2026-09-27", "lexicon_id": 9, "servings": 2, "unverified": false,
         "card": {"headword": "run", "source": "wiktionary", "source_url": "https://en.wiktionary.org/wiki/run",
                  "ipa": [{"ipa": "/ɹʌn/", "tags": ["US"]}],
                  "senses": [{"pos": "verb", "gloss": "To move quickly.", "tags": [], "examples": ["She ran."]},
                             {"pos": "noun", "gloss": "An act of running.", "tags": ["countable"], "examples": []}]}}
        """
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        let w = try d.decode(Word.self, from: Data(json.utf8))
        XCTAssertEqual(w.card?.headword, "run")
        XCTAssertEqual(w.card?.sourceUrl, "https://en.wiktionary.org/wiki/run")
        XCTAssertEqual(w.firstDefinition, "To move quickly.")
        XCTAssertEqual(w.card?.senses.count, 2)
        XCTAssertFalse(w.isUnverified)
        XCTAssertNil(w.card?.senses[0].synonyms)   // D89: cards cached before synonyms still decode
    }

    /// D89: each meaning carries up to 3 synonyms, most common first, as the server sends them.
    func testSensesDecodeSynonyms() throws {
        let card = #"{"headword":"austere","source":"wiktionary","ipa":[],"senses":[{"pos":"adj","gloss":"Grim.","tags":[],"examples":[],"synonyms":["strict","stern","forbidding"]},{"pos":"adj","gloss":"Harsh.","tags":[],"examples":[],"synonyms":[]}]}"#
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        let c = try d.decode(Card.self, from: Data(card.utf8))
        XCTAssertEqual(c.senses[0].synonyms, ["strict", "stern", "forbidding"])
        XCTAssertEqual(c.senses[1].synonyms, [])
    }

    /// The widget reads words.json written by an older build (no card, no unverified).
    func testOldCachedWordDecodes() throws {
        let json = #"[{"id": 1, "word": "bolster", "definition": "to support", "status": "learning", "added": "2026-09-01"}]"#
        let w = try JSONDecoder().decode([Word].self, from: Data(json.utf8))[0]
        XCTAssertNil(w.card)
        XCTAssertNil(w.note)   // D59: caches from before notes
        XCTAssertNil(w.rarity) // D61: and before rarity
        XCTAssertEqual(w.firstDefinition, "to support")
        XCTAssertFalse(w.isUnverified)
    }

    /// D61/D90: the server's band → label and "how often" line; a card cached before D61 has none.
    func testRarityBands() throws {
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        let card = #"{"headword":"exigency","source":"wiktionary","ipa":[],"senses":[],"rarity":{"zipf":2.3,"band":"uncommon"}}"#
        let r = try XCTUnwrap(try d.decode(Card.self, from: Data(card.utf8)).rarity)
        XCTAssertEqual(r.label, "Uncommon")
        XCTAssertEqual(r.often, "about once every 10–100 books")
        XCTAssertEqual(Rarity(zipf: 3.3, band: "occasional").label, "Occasional")
        let rare = Rarity(zipf: 0, band: "rare")
        XCTAssertEqual(rare.label, "Rare"); XCTAssertEqual(rare.often, "less than once every 100 books")
        // the legend lists the four bands most common first, each with its own line
        XCTAssertEqual(Rarity.bands.map(Rarity.label), ["Common", "Occasional", "Uncommon", "Rare"])
        XCTAssertEqual(Set(Rarity.bands.map(Rarity.often)).count, 4)
        XCTAssertNil(try d.decode(Card.self, from: Data(#"{"headword":"x","source":"model","ipa":[],"senses":[]}"#.utf8)).rarity)
    }

    /// Meanings group under their word type in Wiktionary's order; a type that comes back starts a new group.
    func testMeaningsGroupByWordType() {
        func s(_ pos: String?) -> Card.Sense { .init(pos: pos, gloss: "g", tags: [], examples: []) }
        let g = WordCardView.groups([s("noun"), s("noun"), s("verb"), s("adj"), s("noun")])
        XCTAssertEqual(g.map(\.pos), ["noun", "verb", "adj", "noun"])
        XCTAssertEqual(g.map(\.senses.count), [2, 1, 1, 1])
        XCTAssertEqual(g.map(\.first), [0, 2, 3, 4])
        XCTAssertEqual(WordCardView.posName("adj"), "adjective")
        XCTAssertEqual(WordCardView.posName("noun"), "noun")
    }

    /// The word marked in an example: the headword, its forms (a dropped final "e" too), a phrase; never a short
    /// word that merely starts the same.
    func testExampleMarksTheWord() {
        func marks(_ text: String, _ h: String) -> [String] { WordCardView.wordRanges(in: text, headword: h).map { String(text[$0]) } }
        XCTAssertEqual(marks("His uncouth movements were Uncouth.", "uncouth"), ["uncouth", "Uncouth"])
        XCTAssertEqual(marks("They were reneging on the deal.", "renege"), ["reneging"])
        XCTAssertEqual(marks("The sheer cajoling of stakeholders.", "cajole"), ["cajoling"])
        XCTAssertEqual(marks("She bolstered the case.", "bolster"), ["bolstered"])
        XCTAssertEqual(marks("Let us use it.", "use"), ["use"])
        XCTAssertEqual(marks("Click to return to the Home Page.", "home page"), ["Home Page"])
        XCTAssertEqual(marks("A blurry smear of colors.", "myopic"), [])
    }

    func testReaderMatchesPrintedFormToTheWord() {
        let words = [Word(id: 1, word: "bolster", pos: nil, definition: "", status: "learning", added: "", servings: nil),
                     Word(id: 2, word: "bolsterer", pos: nil, definition: "", status: "learning", added: "", servings: nil)]
        XCTAssertEqual(ReaderView.match("Bolstered", in: words)?.id, 1)
        XCTAssertEqual(ReaderView.match("bolsterer", in: words)?.id, 2)  // exact match first
        XCTAssertNil(ReaderView.match("ubiquitous", in: words))
    }

    func testWidgetLinkRoundTrips() {
        XCTAssertEqual(WordLink.id(from: WordLink.url(42)), 42)
        XCTAssertNil(WordLink.id(from: URL(string: "https://example.com/word/42")!))
    }

    /// D81: more than 5 meanings → the first 5 until "Show all"; 5 or fewer always show in full.
    func testLongCardsShowFiveMeaningsFirst() {
        XCTAssertEqual(WordCardView.shownMeanings(17, all: false), 5)
        XCTAssertEqual(WordCardView.shownMeanings(6, all: false), 5)
        XCTAssertEqual(WordCardView.shownMeanings(5, all: false), 5)
        XCTAssertEqual(WordCardView.shownMeanings(2, all: false), 2)
        XCTAssertEqual(WordCardView.shownMeanings(17, all: true), 17)
    }
}
