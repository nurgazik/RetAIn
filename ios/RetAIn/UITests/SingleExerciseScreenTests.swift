import XCTest

/// One exercise alone, from its card under today's practice (D98), on the simulator (dev token, local service): the
/// three cards show, a hangman game started from its card plays, and its answer counts toward today's 15 (D85).
/// Screenshots to /tmp/retain-single-exercise/.
final class SingleExerciseScreenTests: XCTestCase {
    private let out = URL(fileURLWithPath: "/tmp/retain-single-exercise")

    func testOneExerciseFromItsCardCountsTowardTodaysPractice() throws {
        let app = XCUIApplication()
        app.launch()
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        guard app.openPractice() else { throw XCTSkip("not signed in on this simulator") }
        func shot(_ name: String) { try? app.screenshot().pngRepresentation.write(to: out.appending(path: "\(name).png")) }

        for kind in ["fill", "hangman", "write"] {
            XCTAssertTrue(app.buttons["exercise-\(kind)"].exists, "no card for \(kind)")
        }
        shot("01-tab")
        let start = app.buttons["session-start"]
        let before = Self.progress(start.label)
        let hangman = app.buttons["exercise-hangman"]
        guard hangman.isEnabled else { throw XCTSkip("hangman has nothing left today on this account") }

        hangman.tap()
        XCTAssertTrue(app.buttons["hangman-key-e"].waitForExistence(timeout: 45), "hangman didn't open from its card")
        XCTAssertTrue(app.navigationBars["Hangman"].exists, "the screen isn't titled with the exercise")
        XCTAssertFalse(app.staticTexts["exercise-header-hangman"].exists, "the small name shows under the title too")
        XCTAssertFalse(app.navigationBars["Today’s shuffle"].exists, "opened today's shuffle, not the one exercise")
        // The score by the progress stroke, not the old chip (founder's Figma pick, 2026-12-14).
        XCTAssertTrue(app.buttons["exercise-score"].exists, "no score beside the progress stroke")
        XCTAssertTrue(app.buttons["exercise-score"].label.contains("XP today"), "the score doesn't say today's XP")
        XCTAssertFalse(app.buttons["points-chip"].exists, "the XP chip is back inside the exercise")
        shot("02-hangman")
        app.answerPracticeCard("hangman")
        // Still hangman: its next word, the checkpoint between rounds, or back on the tab when it has nothing left.
        let landed = app.buttons["hangman-key-e"].waitForExistence(timeout: 20) || app.buttons["next-round"].exists
            || start.exists
        XCTAssertTrue(landed, "nowhere to go after the game")
        shot("03-after-one-game")

        if !start.exists { app.navigationBars.buttons["Practice"].tap() }
        XCTAssertTrue(start.waitForExistence(timeout: 10), "not back on the tab")
        shot("04-tab-after")
        let after = Self.progress(start.label)
        switch (before, after) {
        case let (b?, a?): XCTAssertEqual(a.done, b.done + 1, "the game didn't count toward today's practice")
        case let (b?, nil): XCTAssertGreaterThanOrEqual(b.done + 1, b.goal, "goal shown as reached too early")
        default: break   // the 15 were already done before the test: Keep going on both sides
        }
    }

    /// The session button's label → today's count: "Start" (0), "Continue · 3 of 15"; nil for Keep going (goal reached).
    private static func progress(_ label: String) -> (done: Int, goal: Int)? {
        if label == "Start" { return (0, 15) }
        let n = label.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        return n.count == 2 ? (n[0], n[1]) : nil
    }
}
