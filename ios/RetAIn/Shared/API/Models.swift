import Foundation

struct Me: Codable { let userId: String; let email: String?; let learningWords: Int; let pieces: Int; let spendTodayUsd: Double?; let spendMonthUsd: Double? }
struct AuthResponse: Codable { let token: String; let userId: String; let newUser: Bool }

struct Word: Codable, Identifiable, Hashable {
    let id: Int
    let word: String
    let pos: String?
    let definition: String
    var status: String
    let added: String
    var servings: Int?
    // D48: the shared word card, and whether the word was found anywhere. Optional so the
    // widget's cached words.json from older builds still decodes.
    var card: Card? = nil
    var unverified: Bool? = nil
    /// The user's own note (D59): a translation, an example, anything. Never sent to a model.
    var note: String? = nil
    /// D96: what the user typed when the server saved the real word instead (aucpicious → auspicious).
    var typed: String? = nil

    /// The widget's line and the list's subtitle: the card's first meaning, else the stored one.
    var firstDefinition: String { card?.senses.first?.gloss ?? definition }
    var rarity: Rarity? { card?.rarity }
    /// D93: what a status is called on screen: retain it → retaining → retained. The server keeps "learning".
    static func statusLabel(_ status: String) -> String { status == "learning" ? "retaining" : status }
    var isUnverified: Bool { unverified ?? false }
}

/// D92: a word's card without saving it (a synonym tapped on a card), and the user's own row if they've saved it.
struct Lookup: Decodable {
    let card: Card
    let saved: Saved?
    struct Saved: Decodable { let id: Int; let status: String }
}

/// D94: a dictionary word offered by the Words tab's search when the user hasn't saved what they typed.
/// D97: the discover deck's cards. `sense` is the meaning to show (0-based; the labeller's choice, often not
/// Wiktionary's first); `source` says why the word is here (community | taste | horizon).
struct DiscoverDeck: Decodable {
    let cards: [DiscoverCard]
    let words: Int                // the reader's words
}

struct DiscoverCard: Decodable, Identifiable, Hashable {
    let word: String
    let gloss: String
    let sense: Int
    let zipf: Double
    let band: String
    let source: String
    let readers: Int?
    let because: String?
    var card: Card?
    var origin: String? = nil     // D97 (on trial): Wiktionary etymology, first sentence
    var id: String { word }
    /// The meaning the deck shows, from the card when it has one.
    var shownSense: Card.Sense? { card.flatMap { sense < $0.senses.count ? $0.senses[sense] : $0.senses.first } }
}

struct DictionaryHit: Decodable, Hashable {
    let headword: String
    let pos: String?
    let gloss: String
    let rarity: Rarity?
    let saved: Bool
}

/// A word card (D48): meanings in Wiktionary's order, examples written by the model.
struct Card: Codable, Hashable {
    let headword: String
    let source: String            // wiktionary | model
    let ipa: [Pronunciation]
    let sourceUrl: String?
    let senses: [Sense]
    var rarity: Rarity? = nil     // D61; nil on cards cached before it
    var anatomy: Anatomy? = nil   // D103: how the word is built; nil = nothing to show, not written yet, or cached before it
    struct Pronunciation: Codable, Hashable { let ipa: String; let tags: [String] }
    struct Sense: Codable, Hashable {
        let pos: String?; let gloss: String; let tags: [String]; let examples: [String]
        var synonyms: [String]? = nil   // D89: up to 3 editor-written Wiktionary synonyms, most common first; nil on cards cached before it
    }
}

/// How a word is built (D103, UX-38): its spelling in consecutive parts that join back to the headword, each
/// with a kind and a short gloss (nil for an everyday word or an ending that only marks the word type), and a
/// literal line reading the parts together. Written once per card by src/service/anatomy.py.
struct Anatomy: Codable, Hashable {
    let parts: [Part]
    let literal: String
    struct Part: Codable, Hashable { let text: String; let kind: String; let gloss: String? }
}

/// How common a word is (D61): wordfreq's Zipf score of the word family (src/service/rarity.py),
/// in four bands, one word each (D90). Shown as a reading-distance icon (RarityIcon), not a score.
struct Rarity: Codable, Hashable {
    let zipf: Double
    let band: String              // common | occasional | uncommon | rare

    /// Most common first; the legend lists them in this order.
    static let bands = ["common", "occasional", "uncommon", "rare"]
    static func label(_ band: String) -> String { info(band).label }
    /// "You'd meet it …", on an ~90,000-word book.
    static func often(_ band: String) -> String { info(band).often }
    private static func info(_ band: String) -> (label: String, often: String) {
        switch band {
        case "common": ("Common", "about once a book or more")
        case "occasional": ("Occasional", "about once every 1–10 books")
        case "uncommon": ("Uncommon", "about once every 10–100 books")
        default: ("Rare", "less than once every 100 books")
        }
    }
    var label: String { Self.label(band) }
    var often: String { Self.often(band) }
}

struct Piece: Codable, Identifiable, Hashable {
    let id: String
    let createdAt: String
    let source: String?
    let title: String?
    let url: String?
    let bodyHtml: String?
    let attrib: String?
    // page metadata for the header (Safari shares); nil for other shares and older reads
    var byline: String? = nil
    var siteName: String? = nil
    var published: String? = nil
    var dek: String? = nil
    let offeredWords: [String]?
    let wordsUsed: [String]?
    let status: String
    let error: String?
    let latencyMs: Int?
    let costUsd: Double?
    var markCount: Int { (bodyHtml ?? "").components(separatedBy: "<mark").count - 1 }
}

struct PieceSummary: Codable, Identifiable, Hashable {
    let id: String
    let createdAt: String
    let source: String?
    let title: String?
    let url: String?
    let wordsUsed: [String]
    let status: String
    let latencyMs: Int?
    let costUsd: Double?
}

struct TransformAccepted: Codable { let pieceId: String; let eventsUrl: String }

enum TransformEvent { case phase(String), piece(Piece), error(String) }

/// The server's answer to a batch of events (D74).
struct EventsResult: Codable { let kept: Int; let duplicates: Int }

enum APIError: LocalizedError {
    case http(Int, String), noSession, decode(String)
    var errorDescription: String? {
        switch self {
        case .http(let c, let m): return "Server said \(c): \(m)"
        case .noSession: return "Not signed in"
        case .decode(let m): return "Bad response: \(m)"
        }
    }
}

/// retain://word/<id> — the widget's tap target (the chevron still advances; UX-14).
enum WordLink {
    static func url(_ id: Int) -> URL { URL(string: "retain://word/\(id)")! }
    static func id(from url: URL) -> Int? {
        guard url.scheme == "retain", url.host() == "word" else { return nil }
        return Int(url.lastPathComponent)
    }
}

// MARK: daily practice (D56) — src/service/practice.py is the contract
struct PracticeSet: Codable {
    let day: String
    var items: [PracticeItem]
    /// Words of the list not yet in a round (D66: one list; the server splits the count by due / not due).
    var remaining: [String: Int]? = nil

    var left: Int { remaining?.values.reduce(0, +) ?? 0 }
}
struct PracticeItem: Codable, Identifiable, Hashable {
    let wordId: Int
    let word: String
    let definition: String
    let box: Int
    var fill: Fill?
    var attempts: Attempts
    var status: String
    var note: String? = nil   // the user's own note (D59), read live from the word
    var part: String? = nil   // today | ahead: due when it joined or not (the server's schedule rule, D66)
    var rounds: [String: Int]? = nil   // D79: the exercises that claimed it (by raw value), each with its round number
    var id: Int { wordId }
    struct Fill: Codable, Hashable {
        let text: String; let source: String; let answer: String?
        var letters: Int? = nil     // the answer's length, for the gap's letter slots (D65); the word stays hidden
        var hint: [String]? = nil   // the Hint's options once asked for (D58): the word + lookalikes
        var wrong: [Wrong]? = nil   // today's wrong tries, each with its own meaning (tap to see)
    }
    struct Wrong: Codable, Hashable, Identifiable { let answer: String; let meaning: String?; var id: String { answer } }
    struct Attempts: Codable, Hashable { var fill: Attempt?; var write: Attempt?; var hangman: Attempt? = nil; var meaning: Attempt? = nil }
    struct Attempt: Codable, Hashable {
        let correct: Int?; let verdict: String?; let reason: String?; let fix: String?; let answer: String?
    }
}
/// A finished hangman game as the server re-checked it (D69).
struct HangmanResult: Codable, Hashable { let won: Bool; let wrong: Int; let word: String; var points: Points? = nil }
/// Right: expected (+ note when another form was typed). Wrong: the answer and its meaning; the word stays hidden (D58).
struct FillResult: Codable, Hashable {
    let correct: Bool; let expected: String?; let note: String?; let answer: String?; let meaning: String?
    var points: Points? = nil
}
struct HintResult: Codable, Hashable { let options: [String] }
/// "Use it or explain it" (D78): `kind` is what the server took the answer for: "write" (a sentence: natural |
/// could-be-better | wrong, with a fix) or "meaning" (an explanation: right | close | wrong). The card's meanings come
/// back either way. `reason` is nil when Jev was sure.
struct WriteResult: Codable, Hashable {
    let kind: String; let verdict: String; let reason: String?; let fix: String?; let meanings: [String]
    var points: Points? = nil
}

/// XP (D76), worked out by the server from its logs: GET /v1/points, and carried by every answer so the app can
/// show what that answer added. `best` is nil until anything has been earned.
struct Points: Codable, Hashable {
    struct Best: Codable, Hashable { let day: String; let xp: Int }
    let day: String; let today: Int; let best: Best?; let week: Int; let total: Int
    /// D101: today is a perfect day (every answer at its exercise's top score), and how many there have been.
    var perfect: Bool? = nil
    var perfectDays: Int? = nil
}

/// The streak and days practised (D74): GET /v1/stats (the parts the Profile and the daily greeting show).
struct UserStats: Codable, Identifiable {
    struct Streak: Codable { let current: Int; let best: Int; let todayCounts: Bool; let totalDays: Int }
    let day: String; let streak: Streak
    let activeDays: [String]?   // every day that counted, oldest first (D104: the greeting's calendar)
    struct Today: Codable { let answers: Int; let piecesRead: Int }
    let today: Today?
    var id: String { day }
}

/// One word's stats (D74), worked out by the server from its logs: GET /v1/words/{id}/stats.
struct WordStats: Codable {
    struct Answer: Codable { let day: String; let kind: String; let result: String; let boxBefore: Int?; let boxAfter: Int? }
    struct Change: Codable { let day: String; let kind: String; let statusBefore: String?; let statusAfter: String }
    struct Confusion: Codable { let answer: String; let times: Int }
    struct FirstTry: Codable { let tries: Int; let clean: Int }
    struct Verdict: Codable { let day: String; let verdict: String? }
    struct ReadIn: Codable { let pieceId: String; let title: String?; let day: String }
    struct Shown: Codable { let reader: Int; let practice: Int }
    struct Hangman: Codable { let games: Int; let won: Int; let avgWrong: Double; let hints: Int }

    let added: String
    let box: Int
    let shown: Shown
    let taps: Int
    let placedInReads: Int
    let answers: [String: [String: Int]]
    let firstPractised: String?
    let lastPractised: String?
    let history: [Answer]
    let changes: [Change]
    let retainedOn: String?
    let timesRelearned: Int
    let tapRate: Double?
    let lapses: Int
    let firstTry: [String: FirstTry]
    let confusedWith: [Confusion]
    let hintDays: Int
    let fillDays: Int
    let medianSeconds: [String: Double]
    let hangman: Hangman?
    let hintRequests: [String: Int]
    let secondsToHint: [String: Double]
    let sentences: [Verdict]
    let readIn: [ReadIn]
    let lastSeen: String?
    let daysSinceSeen: Int?
    let daysToRetain: Int?
    let cardOpens: Int
    let listens: Int
}
