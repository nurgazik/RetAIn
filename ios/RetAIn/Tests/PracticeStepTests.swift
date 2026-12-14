import XCTest
@testable import RetAIn

/// Each exercise has its own next word and its own rounds (D79); today's practice (D85) cycles through them.
final class PracticeStepTests: XCTestCase {
    /// By default every exercise has claimed the word in its round `round` (D79); `claimed` narrows that.
    private func item(_ id: Int, fill: Bool = true, filled: Bool = false, written: Bool = false,
                      status: String = "learning", part: String? = nil, round: Int = 1,
                      claimed: [PracticeExercise] = [.fill, .write, .hangman]) -> PracticeItem {
        let a = PracticeItem.Attempt(correct: 1, verdict: "natural", reason: nil, fix: nil, answer: "x")
        return PracticeItem(wordId: id, word: "w\(id)", definition: "d", box: 0,
                            fill: fill ? .init(text: "A _____ b.", source: "model", answer: nil) : nil,
                            attempts: .init(fill: filled ? a : nil, write: written ? a : nil), status: status, part: part,
                            rounds: Dictionary(uniqueKeysWithValues: claimed.map { ($0.rawValue, round) }))
    }

    // D66: one list — due and not-yet-due words walk together.
    func testOneListWalksInOrder() {
        let items = [item(1, filled: true), item(2, part: "ahead"), item(3)]
        XCTAssertEqual(PracticeExercise.fill.next(items), 1)
    }

    func testDecodesRemainingAndPart() throws {
        let json = #"{"day":"2026-10-28","items":[{"word_id":3,"word":"acumen","definition":"d","box":0,"part":"ahead","#
            + #""fill":null,"attempts":{},"status":"learning","rounds":{"hangman":2}}],"remaining":{"today":0,"ahead":40}}"#
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        let s = try d.decode(PracticeSet.self, from: Data(json.utf8))
        XCTAssertEqual(s.items.first?.part, "ahead"); XCTAssertEqual(s.left, 40)
        XCTAssertEqual(s.items.first?.rounds, ["hangman": 2])
    }

    /// D72: inside a round each exercise has its own fixed order; rounds still go in list order.
    func testEachExerciseShufflesItsRoundOnItsOwn() {
        let round1 = (1...5).map { item($0) }, round2 = (6...10).map { item($0, round: 2) }
        let items = round1 + round2
        func walk(_ e: PracticeExercise) -> [Int] {  // answer words in the order the exercise offers them
            var xs = items, out: [Int] = []
            while let i = e.next(xs, day: "2026-11-02") {
                out.append(xs[i].wordId)
                let a = PracticeItem.Attempt(correct: 1, verdict: "natural", reason: nil, fix: nil, answer: "x")
                switch e { case .fill: xs[i].attempts.fill = a; case .write: xs[i].attempts.write = a; case .hangman: xs[i].attempts.hangman = a }
            }
            return out
        }
        let fill = walk(.fill), hang = walk(.hangman)
        XCTAssertEqual(Set(fill.prefix(5)), Set(1...5)); XCTAssertEqual(Set(fill.suffix(5)), Set(6...10))  // rounds in order
        XCTAssertEqual(Set(hang.prefix(5)), Set(1...5))
        XCTAssertNotEqual(fill, hang, "two exercises walk the same order")
        XCTAssertNotEqual(fill, Array(1...10), "no shuffle at all")
        XCTAssertEqual(walk(.fill), fill, "the order changes on reopening")
        XCTAssertNotEqual(PracticeExercise.fill.next(items, day: "2026-11-03"), nil)
    }

    /// D79: an exercise only walks the words it claimed; the rest are for its next round.
    func testAnExerciseOnlyWalksTheWordsItClaimed() {
        let items = (1...5).map { item($0, claimed: [.write]) } + (6...10).map { item($0, claimed: [.fill]) }
        let set = PracticeSet(day: "2026-11-30", items: items, remaining: ["today": 0, "ahead": 3])
        XCTAssertTrue((0..<5).contains(PracticeExercise.write.next(items, day: set.day)!))
        XCTAssertTrue((5..<10).contains(PracticeExercise.fill.next(items, day: set.day)!))
        XCTAssertNil(PracticeExercise.hangman.next(items))  // nothing claimed yet: the app asks for a round
        XCTAssertEqual(PracticeExercise.hangman.more(set), 13)
        XCTAssertEqual(PracticeExercise.write.more(set), 8)    // fill's five + three not yet in the set
    }

    /// D79: a finished round → the checkpoint while words are left for this exercise, else back to the chooser.
    func testARoundDoneOffersTheNextOnlyWhenWordsAreLeft() {
        let done = (1...5).map { item($0, written: true, claimed: [.write]) }
        var set = PracticeSet(day: "2026-11-30", items: done + [item(6, claimed: [.fill])], remaining: ["today": 0, "ahead": 0])
        XCTAssertNil(PracticeExercise.write.next(set.items)); XCTAssertEqual(PracticeExercise.write.more(set), 1)
        set.items[5].attempts.write = set.items[0].attempts.write
        XCTAssertEqual(PracticeExercise.write.more(set), 0)
    }

    /// D98: an exercise's card under today's practice is open while it has a word ready or one it can still claim.
    func testAnExerciseIsAvailableWhileItHasWordsNowOrToClaim() {
        let written = (1...5).map { item($0, written: true, claimed: [.write]) }
        var set = PracticeSet(day: "2026-12-12", items: written, remaining: ["today": 0, "ahead": 2])
        XCTAssertTrue(PracticeExercise.write.available(set))     // its round is done, two words still to claim
        set.remaining = ["today": 0, "ahead": 0]
        XCTAssertFalse(PracticeExercise.write.available(set))    // done for today
        XCTAssertTrue(PracticeExercise.hangman.available(set))   // the same words are still open to hangman
        let noSentence = PracticeSet(day: "2026-12-12", items: [item(1, fill: false, claimed: [])],
                                     remaining: ["today": 0, "ahead": 0])
        XCTAssertFalse(PracticeExercise.fill.available(noSentence))  // no fill-in sentence: nothing for fill-in
        XCTAssertTrue(PracticeExercise.write.available(noSentence))
    }

    func testEachExerciseWalksItsOwnWords() {
        let items = [item(1, filled: true), item(2, written: true)]
        XCTAssertEqual(PracticeExercise.fill.next(items), 1)
        XCTAssertEqual(PracticeExercise.write.next(items), 0)
    }

    func testWritingNeedsNoFillInFirst() {
        XCTAssertEqual(PracticeExercise.write.next([item(1), item(2)]), 0)
    }

    func testAWordWithoutAFillInIsOnlyInWriting() {
        let items = [item(1, fill: false)]
        XCTAssertNil(PracticeExercise.fill.next(items))
        XCTAssertEqual(PracticeExercise.write.next(items), 0)
    }

    func testRetainedWordsLeaveBothExercises() {
        let items = [item(1, status: "retained"), item(2, filled: true, written: true)]
        XCTAssertNil(PracticeExercise.fill.next(items)); XCTAssertNil(PracticeExercise.write.next(items))
    }

    // D78: "Use it or explain it" needs no fill-in sentence; an explanation or a sentence both finish the word there.
    func testAnExplanationFinishesUseItOrExplainIt() throws {
        let items = [item(1, fill: false), item(2, filled: true)]
        XCTAssertEqual(PracticeExercise.write.next(items), 0)
        let json = #"{"day":"2026-11-25","items":[{"word_id":3,"word":"affable","definition":"d","box":0,"fill":null,"#
            + #""attempts":{"meaning":{"correct":null,"verdict":"close","reason":"r","fix":null,"answer":"polite"}},"#
            + #""status":"learning"}]}"#
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        let s = try d.decode(PracticeSet.self, from: Data(json.utf8))
        XCTAssertEqual(s.items[0].attempts.meaning?.verdict, "close")
        XCTAssertNil(PracticeExercise.write.next(s.items))
        XCTAssertTrue(PracticeExercise.write.done(s.items[0]))
        let r = try d.decode(WriteResult.self, from: Data(
            #"{"kind":"meaning","verdict":"right","reason":null,"fix":null,"meanings":["(adj) a"]}"#.utf8))
        XCTAssertEqual(r.kind, "meaning"); XCTAssertEqual(r.meanings, ["(adj) a"])
    }

    func testDecodesTheServerShape() throws {
        let json = #"{"day":"2026-10-04","items":[{"word_id":3,"word":"acumen","definition":"d","box":0,"#
            + #""fill":{"text":"It takes _____.","source":"read"},"attempts":{},"status":"learning"}]}"#
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        let s = try d.decode(PracticeSet.self, from: Data(json.utf8))
        XCTAssertEqual(s.items.first?.fill?.source, "read"); XCTAssertNil(s.items.first?.attempts.fill)
        XCTAssertNil(s.items.first?.fill?.hint)
        XCTAssertNil(s.items.first?.part); XCTAssertEqual(s.left, 0)  // a set from before D60
        XCTAssertNil(s.items.first?.rounds); XCTAssertNil(PracticeExercise.write.next(s.items))  // before D79: unclaimed
    }

    func testDecodesWrongTriesAndAWrongResult() throws {
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        let fill = #"{"text":"It takes _____.","source":"model","wrong":[{"answer":"album","meaning":"A book of photos."}]}"#
        XCTAssertEqual(try d.decode(PracticeItem.Fill.self, from: Data(fill.utf8)).wrong?.first?.answer, "album")
        let r = try d.decode(FillResult.self, from: Data(#"{"correct":false,"answer":"album","meaning":null}"#.utf8))
        XCTAssertFalse(r.correct); XCTAssertNil(r.expected)
    }

    // MARK: today's practice (D85)

    func testTheSessionIsFifteenWhenTheListIsLong() {
        let set = PracticeSet(day: "2026-12-05", items: (1...5).map { item($0) }, remaining: ["today": 0, "ahead": 30])
        let s = DailySession(practice: set)
        XCTAssertEqual(s.done, 0); XCTAssertEqual(s.goal, 15); XCTAssertFalse(s.reached)
        XCTAssertEqual(s.minutes, 7)
        XCTAssertEqual(s.order, [.fill, .hangman, .write])
    }

    func testFewWordsMakeAShorterSession() {
        let s = DailySession(practice: PracticeSet(day: "2026-12-05", items: (1...4).map { item($0) }, remaining: [:]))
        XCTAssertEqual(s.goal, 12)  // 4 words × 3 exercises
        let noFill = DailySession(practice: PracticeSet(day: "2026-12-05", items: [item(1, fill: false)], remaining: [:]))
        XCTAssertEqual(noFill.goal, 2)  // no fill-in sentence: hangman and use it only
    }

    /// Every answer today counts, whichever way it came; the cycle carries on from the count.
    func testTheCountComesFromTodaysAnswers() {
        var items = (1...10).map { item($0) }
        let a = PracticeItem.Attempt(correct: 1, verdict: "natural", reason: nil, fix: nil, answer: "x")
        items[0].attempts.fill = a; items[1].attempts.hangman = a; items[2].attempts.meaning = a; items[3].attempts.fill = a
        let s = DailySession(practice: PracticeSet(day: "2026-12-05", items: items, remaining: ["ahead": 20]))
        XCTAssertEqual(s.done, 4); XCTAssertEqual(s.words, 4)
        XCTAssertEqual(s.order.first, .hangman)  // fill-in 2, hangman 1, use it 1: least done, tie in cycle order
    }

    /// D99: the session serves the exercise least done today; alone it is the same cycle as before.
    func testTheSessionCatchesUpTheExercisesPractisedLeast() {
        var items = (1...20).map { item($0) }
        let a = PracticeItem.Attempt(correct: 1, verdict: "natural", reason: nil, fix: nil, answer: "x")
        func order() -> [PracticeExercise] { DailySession(practice: PracticeSet(day: "2026-12-12", items: items, remaining: ["ahead": 20])).order }
        XCTAssertEqual(order(), [.fill, .hangman, .write])
        items[0].attempts.fill = a
        XCTAssertEqual(order().first, .hangman)
        items[1].attempts.hangman = a
        XCTAssertEqual(order().first, .write)
        items[2].attempts.write = a
        XCTAssertEqual(order().first, .fill)            // 1 / 1 / 1: back to the start of the cycle
        for i in 3..<12 { items[i].attempts.fill = a }   // fill-in up to 10, practised alone
        XCTAssertEqual(order(), [.hangman, .write, .fill])
        items[12].attempts.hangman = a
        XCTAssertEqual(order().first, .write)           // hangman 2, use it 1: alternates between the two
    }

    /// D101: the goal is 5 of each; past an exercise's 5 is free practice, which Keep going still counts.
    func testEachExerciseCountsItsFiveTowardTheGoal() {
        var items = (1...20).map { item($0) }
        let a = PracticeItem.Attempt(correct: 1, verdict: "natural", reason: nil, fix: nil, answer: "x")
        for i in 0..<10 { items[i].attempts.fill = a }   // ten fill-ins, nothing else
        let s = DailySession(practice: PracticeSet(day: "2026-12-14", items: items, remaining: ["ahead": 20]))
        XCTAssertEqual(s.counted(.fill), 5); XCTAssertEqual(s.done, 5); XCTAssertEqual(s.answered, 10)
        XCTAssertEqual(s.goal, 15); XCTAssertFalse(s.reached)
        XCTAssertEqual(s.order.first, .hangman)
    }

    /// D101 point 8: an exercise with fewer words keeps its own smaller share; no other exercise takes it.
    func testAnExerciseShortOfWordsHasASmallerShare() {
        var items = (1...8).map { item($0, fill: $0 <= 3) }   // 8 words, only 3 with a fill-in sentence
        let s = DailySession(practice: PracticeSet(day: "2026-12-14", items: items, remaining: [:]))
        XCTAssertEqual([s.target(.fill), s.target(.hangman), s.target(.write)], [3, 5, 5]); XCTAssertEqual(s.goal, 13)
        let a = PracticeItem.Attempt(correct: 1, verdict: "natural", reason: nil, fix: nil, answer: "x")
        for i in 0..<3 { items[i].attempts.fill = a }
        XCTAssertEqual(DailySession(practice: PracticeSet(day: "2026-12-14", items: items, remaining: [:])).done, 3)
    }

    func testTheGoalIsReachedAndMissesComeBack() {
        var items = (1...5).map { item($0) }
        let right = PracticeItem.Attempt(correct: 1, verdict: "natural", reason: nil, fix: nil, answer: "x")
        let wrong = PracticeItem.Attempt(correct: 0, verdict: "wrong", reason: nil, fix: nil, answer: "x")
        for i in items.indices { items[i].attempts = .init(fill: right, write: right, hangman: right) }
        items[2].attempts.hangman = wrong
        let s = DailySession(practice: PracticeSet(day: "2026-12-05", items: items, remaining: ["ahead": 30]))
        XCTAssertEqual(s.done, 15); XCTAssertTrue(s.reached); XCTAssertEqual(s.goal, 15)
        XCTAssertEqual(s.missed.map(\.wordId), [3])
        XCTAssertGreaterThan(s.open, 0)  // Keep going is offered
    }

    func testDecodesAHintAlreadyAskedFor() throws {
        let json = #"{"text":"It takes _____.","source":"model","hint":["acumen","album","cumin","acorn"]}"#
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        XCTAssertEqual(try d.decode(PracticeItem.Fill.self, from: Data(json.utf8)).hint?.count, 4)
    }
}
