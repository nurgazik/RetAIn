#if DEBUG
/// UI tests only (debug builds): `-exploreDemo` makes Explore words deal these two cards, with no server calls, so a
/// worst case can be checked on any screen and text size. The first is as long as a deck card gets (the longest word
/// and meaning in the pool, three similar words, a full-length origin); the second is short.
enum ExploreDemoCards {
    static var on: Bool { CommandLine.arguments.contains("-exploreDemo") }

    static let all: [DiscoverCard] = [
        card("intersectionality", because: "counterproductive",
             gloss: "A railway, typically on a steep slope, in which a pair of cars connected by a cable travel in "
                + "opposite directions, the ascending car counterbalancing the descending one, often with a passing "
                + "loop halfway along the line so that the two cars can pass each other on a single track; also, the "
                + "theory that overlapping social identities compound one another.",
             example: "Her essay argued that intersectionality explains why the policy, which looked neutral on paper, "
                + "fell hardest on the women who were already at the margins of three different systems at once.",
             similar: ["interconnectedness", "overlapping identities", "compound disadvantage"],
             origin: "From intersectional + -ity, coined by the American legal scholar Kimberlé Crenshaw in 1989, "
                + "from intersection, from Latin intersectiō (“a cutting asunder”), from inter…"),
        card("lull", because: nil, gloss: "A period of reduced activity; a respite.",
             example: "There was a brief lull in the conversation.", similar: ["respite"], origin: "From Middle English lullen."),
    ]

    private static func card(_ word: String, because: String?, gloss: String, example: String, similar: [String],
                             origin: String) -> DiscoverCard {
        let sense = Card.Sense(pos: "noun", gloss: gloss, tags: [], examples: [example], synonyms: similar)
        return DiscoverCard(word: word, gloss: gloss, sense: 0, zipf: 2.5, band: "uncommon", source: because == nil ? "horizon" : "taste",
                            readers: nil, because: because,
                            card: Card(headword: word, source: "wiktionary", ipa: [.init(ipa: "/ˌɪntəˌsɛkʃəˈnælɪti/", tags: [])],
                                       sourceUrl: nil, senses: [sense]),
                            origin: origin)
    }
}
#endif
