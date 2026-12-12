import XCTest

/// Today's practice (D85, D86, D98, D99): walks the session on the simulator (dev token, local service) to its end screen,
/// then one Keep-going turn of 3 to the light checkpoint, checking the order along the way: the exercise least done today
/// comes first, so once all three have come the counts are level and it cycles fill-in → hangman → use it.
/// Screenshots to /tmp/retain-session/.
final class DailySessionScreenTests: XCTestCase {
    private let out = URL(fileURLWithPath: "/tmp/retain-session")

    func testTodaysPracticeRunsToTheEndAndKeepsGoing() throws {
        let app = XCUIApplication()
        app.launch()
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        guard app.openPractice() else { throw XCTSkip("not signed in on this simulator") }
        var shots = 0
        func shot(_ name: String) {
            shots += 1
            try? app.screenshot().pngRepresentation.write(to: out.appending(path: String(format: "%02d-%@.png", shots, name)))
        }
        shot("tab")
        for kind in ["fill", "hangman", "write"] {   // one card per exercise under today's practice (D98)
            XCTAssertTrue(app.buttons["exercise-\(kind)"].exists, "no card for \(kind)")
        }
        XCTAssertFalse(app.staticTexts["WORDS SO FAR TODAY"].exists, "today's word list is gone (D86)")
        app.buttons["session-start"].tap()

        let pause = app.buttons["session-finish"]
        /// Answers cards until the session pauses; returns the kinds in the order they came.
        func answerUntilPause(max: Int) -> [String] {
            var kinds: [String] = []
            while kinds.count < max, let kind = app.practiceCard() {
                kinds.append(kind)
                if kinds.count <= 3 { shot("card-\(kind)") }
                app.answerPracticeCard(kind)
                if pause.waitForExistence(timeout: 2) { break }
            }
            return kinds
        }

        let seen = answerUntilPause(max: 16)
        XCTAssertTrue(pause.waitForExistence(timeout: 10), "the session never paused")
        shot("end")
        XCTAssertFalse(seen.isEmpty)

        let keepGoing = app.buttons["keep-going"]
        XCTAssertTrue(keepGoing.exists, "no Keep going on a long list")
        keepGoing.tap()
        let extra = answerUntilPause(max: 4)
        XCTAssertEqual(extra.count, 3, "Keep going is one turn of 3: \(extra)")
        // Earlier answers today (one exercise alone) may make a kind repeat while it catches up (D99); from the card
        // where the last of the three first comes, each kind is followed by the next (none skipped on a long list).
        let all = seen + extra, cycle = ["fill", "hangman", "write"]
        let level = cycle.map { all.firstIndex(of: $0) ?? all.count }.max()!
        if level < all.count {
            for (a, b) in zip(all[level...], all[(level + 1)...]) {
                XCTAssertEqual(cycle[(cycle.firstIndex(of: a)! + 1) % 3], b, "out of cycle once level: \(all)")
            }
        }
        XCTAssertTrue(pause.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["+3 more done"].exists, "the light checkpoint didn't show")
        shot("keep-going-checkpoint")
        pause.tap()
        XCTAssertTrue(app.buttons["session-start"].waitForExistence(timeout: 10), "not back on the tab")
        shot("tab-done")
    }
}
