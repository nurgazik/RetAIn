import SwiftUI
import XCTest
@testable import RetAIn

/// break-ui pass (2026-11-30): the word card, hangman and the fill-in gap rendered with worst-case data at
/// several text sizes and phone widths. No assertions yet: these record what breaks today, so the
/// fixes can be judged against the same data. Screenshots go to $SHOTS_DIR/retain-worst-case
/// (pass TEST_RUNNER_SHOTS_DIR to xcodebuild) and into the test report as attachments.
@MainActor
final class WorstCaseScreenshotTests: XCTestCase {
    /// iPhone 17e / SE / mini width, and iPhone 17.
    static let narrow: CGFloat = 375, wide: CGFloat = 402, screen: CGFloat = 852
    static let sizes: [(String, DynamicTypeSize)] = [("default", .large), ("xxxl", .xxxLarge), ("ax3", .accessibility3)]

    /// The real card with the most meanings in the dev account (17, from Wiktionary, CC BY-SA 4.0): since D81 it
    /// shows 5, then "Show all 17 meanings", with the buttons under them.
    func testWordCardWithSeventeenMeanings() throws {
        let card = Card(headword: "undercut", source: "wiktionary", ipa: [.init(ipa: "/ˈʌndə(ɹ)kʌt/", tags: [])],
                        sourceUrl: "https://en.wiktionary.org/wiki/undercut", senses: try Self.undercutSenses(),
                        rarity: Rarity(zipf: 3.28, band: "occasional"))
        let word = Word(id: 1, word: "undercut", pos: nil, definition: "", status: "learning", added: "2026-11-30",
                        servings: 3, card: card)
        for (name, size) in Self.sizes {
            try shoot("card-17-meanings-\(name)", WordCardView(word: word, onStatus: { _ in }), width: Self.wide, size: size)
        }
    }

    /// The header row: a long headword, the "from" line (the saved form differs), and the status chip, with
    /// two pronunciations and the AI badge on the line below.
    func testWordCardHeaderWithSavedForm() throws {
        let card = Card(headword: "anachronism", source: "model",
                        ipa: [.init(ipa: "/əˈnækɹəˌnɪzəm/", tags: ["US"]), .init(ipa: "/əˈnakɹəˌnɪz(ə)m/", tags: ["UK"])],
                        sourceUrl: nil, senses: [.init(pos: "noun", gloss: "Something placed in the wrong period of time.",
                                                       tags: [], examples: [])],
                        rarity: Rarity(zipf: 2.4, band: "uncommon"))
        let word = Word(id: 2, word: "anachronisms", pos: nil, definition: "", status: "learning", added: "2026-11-30",
                        servings: 1, card: card)
        for (name, size) in Self.sizes {
            try shoot("card-header-\(name)", WordCardView(word: word, onStatus: { _ in }), width: Self.narrow, size: size)
        }
    }

    /// D90: the rarity legend popover's content (all four icons, this word's band marked), at every text size:
    /// its width is fixed, so large text must wrap rather than clip.
    func testRarityLegend() throws {
        for (name, size) in Self.sizes {
            try shoot("rarity-legend-\(name)", RarityLegend(current: "uncommon").background(Color.card), width: Self.narrow, size: size)
        }
    }

    /// D89: the "similar" line under a meaning. Worst real case: squander's two longest editor-written synonyms,
    /// which must wrap rather than run off the edge at narrow width and large text.
    func testWordCardSynonymPills() throws {
        let card = Card(headword: "squander", source: "wiktionary", ipa: [], sourceUrl: "https://en.wiktionary.org/wiki/squander",
                        senses: [.init(pos: "verb", gloss: "To waste, lavish, splurge; to spend lavishly or profusely.",
                                       tags: [], examples: [],
                                       synonyms: ["throw away", "make ducks and drakes of", "play ducks and drakes with"]),
                                 .init(pos: "verb", gloss: "To scatter.", tags: [], examples: [], synonyms: ["waste", "blow", "lavish"])],
                        rarity: Rarity(zipf: 3.23, band: "occasional"))
        let word = Word(id: 3, word: "squander", pos: nil, definition: "", status: "learning", added: "2026-12-06",
                        servings: 0, card: card)
        for (name, size) in Self.sizes {
            try shoot("card-synonyms-\(name)", WordCardView(word: word, onStatus: { _ in }), width: Self.narrow, size: size)
        }
    }

    /// The card's layout (word type headings, a "similar" line, one example then "N more"), on real data:
    /// uncouth from the dev account, two adjective meanings with 3 examples each.
    func testWordCardUncouth() throws {
        let ex1 = ["His uncouth movements during the formal gala made it clear he was entirely out of his element.",
                   "She felt terribly uncouth when she accidentally knocked over the crystal glasses with her heavy-handed gestures.",
                   "The protagonist's uncouth attempts at dancing only served to heighten the tension in the ballroom."]
        let ex2 = ["Despite his immense wealth, his uncouth jokes and lack of manners alienated his high-society peers.",
                   "The critic dismissed the film for its uncouth dialogue and reliance on cheap shock value.",
                   "They were taken aback by his uncouth behavior, which seemed wildly inappropriate for such a sophisticated setting."]
        let card = Card(headword: "uncouth", source: "wiktionary", ipa: [.init(ipa: "/ʌnˈkuːθ/", tags: [])],
                        sourceUrl: "https://en.wiktionary.org/wiki/uncouth",
                        senses: [.init(pos: "adj", gloss: "Clumsy, awkward.", tags: [], examples: ex1, synonyms: ["inept", "bumbling"]),
                                 .init(pos: "adj", gloss: "Unrefined, crude.", tags: [], examples: ex2, synonyms: ["uncivil", "churlish", "bumptious"])],
                        rarity: Rarity(zipf: 2.52, band: "uncommon"))
        var word = Word(id: 4, word: "uncouth", pos: nil, definition: "", status: "learning", added: "2026-12-06", servings: 2, card: card)
        word.note = "Неотесанный, невоспитанный"
        for (name, size) in Self.sizes {
            try shoot("card-uncouth-\(name)", WordCardView(word: word, onStatus: { _ in }), width: Self.wide, size: size)
        }
    }

    /// Hangman's tiles: 13 letters (the longest saved word today), then 18 and 19; over 12 they wrap (D84).
    func testHangmanLongWords() throws {
        for w in ["anachronistic", "disproportionately", "incomprehensibility"] {
            let item = Self.item(w, sentence: "Nothing in the report was _____ to the board.")
            for width in [Self.narrow, Self.wide] {
                try shoot("hangman-\(w.count)-letters-\(Int(width))",
                          HangmanCard(item: item, onFinish: { _, _, _ in true }, onOpenCard: {}, onNext: {}),
                          width: width, size: .large)
            }
        }
    }

    /// The fill-in gap can't break across lines; its cells grow with the text size.
    func testFillGapAtLargeText() throws {
        let sentence = "The costumes were deliberately _____, mixing Victorian lace with digital watches."
        for (name, size) in Self.sizes {
            try shoot("fill-13-letters-\(name)",
                      FillSentence(text: sentence, letters: 13, gap: .typing("")).padding(),
                      width: Self.narrow, size: size)
        }
    }

    // MARK: helpers

    static func item(_ word: String, sentence: String) -> PracticeItem {
        PracticeItem(wordId: 1, word: word, definition: "Not able to be understood.", box: 1,
                     fill: .init(text: sentence, source: "model", answer: nil, letters: word.count),
                     attempts: .init(fill: nil, write: nil), status: "learning")
    }

    static func undercutSenses() throws -> [Card.Sense] {
        try JSONDecoder().decode([Card.Sense].self, from: Data(undercutJSON.utf8))
    }

    /// Renders the view in a phone-sized window, top-aligned on the app's paper, and saves a PNG.
    /// D100 on the other screens: the pieces the checkpoint, end screen, exercise headers, answer verdicts, Words and
    /// Profile are built from, with long numbers and labels, at narrow width. (The end screen itself needs a day's
    /// practice answered, so it is checked on the phone.)
    func testLookV2Pieces() throws {
        let pieces = VStack(alignment: .leading, spacing: 18) {
            IllustratedMessage(image: "illo-round", title: "Round done", message: "128 more words on your list")
            StatColumns(columns: [.init(value: "15", label: "exercises"), .init(value: "1,240", label: "XP today"),
                                  .init(value: "12,345", label: "best day", note: "Dec 12")])
                .padding(.vertical, 16).paperCard(radius: 18)
            ExerciseLabel(kind: .fill); ExerciseLabel(kind: .hangman); ExerciseLabel(kind: .write)
            VerdictTitle(title: "Correct", tone: .right)
            VerdictTitle(title: "Could be better", tone: .nearly)
            VerdictTitle(title: "Got it · 3 wrong guesses", tone: .right)
            IllustratedRow(image: "illo-explore", title: "Explore words", subtitle: "New words to retain, one card at a time")
                .padding(14).paperCard()
            HStack { Button("Mark as retained") {}.buttonStyle(TextButtonStyle())
                     Button("Delete") {}.buttonStyle(TextButtonStyle(destructive: true)) }
        }
        .padding()
        for (name, size) in Self.sizes {
            try shoot("look-v2-pieces-\(name)", pieces, width: Self.narrow, size: size)
        }
    }

    private func shoot<V: View>(_ name: String, _ view: V, width: CGFloat, size: DynamicTypeSize) throws {
        let root = view.environment(\.dynamicTypeSize, size)
            .frame(width: width, height: Self.screen, alignment: .top)
            .background(Color.paper)
        let host = UIHostingController(rootView: root)
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene.map { UIWindow(windowScene: $0) } ?? UIWindow()
        window.frame = CGRect(x: 0, y: 0, width: width, height: Self.screen)
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        host.view.frame = window.bounds
        host.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))   // let fonts, layout and the first frame settle
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-worst-case")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try XCTUnwrap(image.pngData()).write(to: dir.appending(path: "\(name).png"))
        let attachment = XCTAttachment(image: image)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Exported from data/service.db (senses of "undercut", in order), 2026-11-30.
    static let undercutJSON = #"""
    [{"pos":"noun","gloss":"A cut made in the lower part of something; the material so removed.","tags":[],"examples":["The carpenter carefully checked the undercut to ensure the joint would sit flush against the frame.","The structural integrity of the cliff was compromised by a deep undercut caused by years of tidal erosion."]},{"pos":"noun","gloss":"The notch cut in a tree to direct its fall when being felled.","tags":[],"examples":["Before swinging the axe, the logger spent several minutes precisely carving the undercut into the trunk.","If the undercut is too shallow, the tree might not fall in the intended direction, posing a massive safety risk."]},{"pos":"noun","gloss":"The underside of a sirloin of beef; the fillet.","tags":[],"examples":["The chef recommended the undercut for the steak, noting that it was significantly more tender than the rest of the sirloin.","We ordered a thick-cut undercut, seared perfectly on the outside while remaining juicy in the middle."]},{"pos":"noun","gloss":"A hairstyle that is shaved or clipped short on the sides and kept long on the top.","tags":[],"examples":["She decided to go for a bold new look, sporting a sharp undercut that emphasized her cheekbones.","The barber spent extra time fading the undercut to ensure a seamless transition between the shaved sides and the long hair on top."]},{"pos":"noun","gloss":"A blow dealt upward.","tags":[],"examples":["The fighter ended the round with a devastating undercut that caught his opponent completely off guard.","He struggled to defend against the boxer's relentless series of jabs and sudden undercuts."]},{"pos":"noun","gloss":"A section of a mold or pattern with negative draft angle","tags":[],"examples":[]},{"pos":"noun","gloss":"A pit stop strategy in which a driver seeks to gain an advantage over someone by pitting before them and using fresh tyres to make up time.","tags":[],"examples":[]},{"pos":"noun","gloss":"The continuation of the saddle of a rabbit's coat toward the front legs.","tags":[],"examples":[]},{"pos":"verb","gloss":"To sell (something) at a lower price, or to work for lower wages, than a competitor.","tags":[],"examples":[]},{"pos":"verb","gloss":"To create an overhang by cutting away material from underneath.","tags":[],"examples":[]},{"pos":"verb","gloss":"To undermine.","tags":[],"examples":[]},{"pos":"verb","gloss":"To strike a heavy blow upward.","tags":[],"examples":[]},{"pos":"verb","gloss":"To employ the undercut strategy.","tags":[],"examples":[]},{"pos":"verb","gloss":"To downplay or minimize.","tags":[],"examples":[]},{"pos":"adj","gloss":"Produced by undercutting.","tags":["not-comparable"],"examples":[]},{"pos":"adj","gloss":"Designed so as to cut from the underside.","tags":["not-comparable"],"examples":[]},{"pos":"adj","gloss":"Having the parts in relief cut under.","tags":["not-comparable"],"examples":[]}]
    """#
}
