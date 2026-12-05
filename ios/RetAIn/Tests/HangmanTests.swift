import XCTest
@testable import RetAIn

/// Hangman's rules (D69); the server replays the same log the same way (practice.hangman_result).
final class HangmanTests: XCTestCase {
    func testAWinShowsEveryOccurrence() {
        var g = HangmanGame(word: "assuage")
        XCTAssertTrue(g.guess("s"))
        XCTAssertEqual((0..<7).filter(g.shown), [1, 2])
        for c in "zauge" { g.guess(c) }
        XCTAssertTrue(g.won); XCTAssertEqual(g.wrong, 1)
        XCTAssertFalse(g.guess("q"))  // over: ignored
        XCTAssertEqual(g.guesses.count, 6)
    }

    func testSixWrongLoses() {
        var g = HangmanGame(word: "gait")
        for c in "bcdefh" { g.guess(c) }
        XCTAssertTrue(g.lost); XCTAssertFalse(g.won); XCTAssertEqual(g.wrong, HangmanGame.lives)
    }

    func testRepeatsDontCostALifeAndSpacesAreShown() {
        var g = HangmanGame(word: "ad hoc")
        g.guess("z"); g.guess("z")
        XCTAssertEqual(g.wrong, 1)
        XCTAssertTrue(g.shown(2)); XCTAssertFalse(g.isKey(2))
        for c in "adhoc" { g.guess(c) }
        XCTAssertTrue(g.won)
    }

    func testTheHintNoteHidesTheWordAndItsForms() {
        XCTAssertEqual(YourNote.hidingWord("Adversities make us — невзгоды; adverse winds", word: "adversity"),
                       "_____ make us — невзгоды; _____ winds")
        XCTAssertEqual(YourNote.hidingWord("to give UP hope", word: "give up"), "to _____ _____ hope")
        XCTAssertEqual(YourNote.hidingWord("смелость", word: "temerity"), "смелость")
    }

    /// UX-30: long words wrap onto even rows of at most 12 cells; phrases break after a space.
    func testLongWordsWrapOntoRows() {
        let lengths = { (w: String) in HangmanCard.rows(w).map(\.count) }
        XCTAssertEqual(lengths("disproportional"), [8, 7])
        XCTAssertEqual(lengths("anachronism"), [11])                     // fits one row
        XCTAssertEqual(lengths("incomprehensibility"), [10, 9])
        XCTAssertEqual(lengths(String(repeating: "a", count: 40)), [10, 10, 10, 10])   // the app's longest word
        XCTAssertEqual(lengths("take something for granted"), [5, 10, 11])  // "take ", "something ", "for granted"
        XCTAssertEqual(HangmanCard.rows("incomprehensibility and").flatMap { $0 }, Array(0..<23))  // every cell once
    }
}
