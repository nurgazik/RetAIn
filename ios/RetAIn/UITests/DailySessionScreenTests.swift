import XCTest

/// Today's practice (D85): walks the session on the simulator (dev token, local service) to its end screen, then one
/// Keep-going cycle of 3 to the light checkpoint, checking the cycle fill-in → hangman → use it along the way.
/// Screenshots to /tmp/retain-session/.
final class DailySessionScreenTests: XCTestCase {
    private let out = URL(fileURLWithPath: "/tmp/retain-session")

    func testTodaysPracticeRunsToTheEndAndKeepsGoing() throws {
        let app = XCUIApplication()
        app.launch()
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let tab = app.tabBars.buttons["Practice"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        tab.tap()
        var shots = 0
        func shot(_ name: String) {
            shots += 1
            try? app.screenshot().pngRepresentation.write(to: out.appending(path: String(format: "%02d-%@.png", shots, name)))
        }
        func dismissAlert() { if app.alerts.firstMatch.waitForExistence(timeout: 1) { app.alerts.buttons["Not now"].tap() } }

        let start = app.buttons["session-start"]
        XCTAssertTrue(start.waitForExistence(timeout: 60), "today's practice card didn't load")
        shot("card")
        start.tap()

        let headers: [(String, String)] = [("FILL IN THE WORD", "fill"), ("HANGMAN", "hangman"), ("USE IT OR EXPLAIN IT", "write")]
        let pause = app.buttons["session-finish"]
        var seen: [String] = []
        /// Answers cards until the session pauses; returns the kinds in the order they came.
        func answerUntilPause(max: Int) -> [String] {
            var kinds: [String] = []
            while kinds.count < max {
                var kind: String?
                let deadline = Date().addingTimeInterval(45)
                while kind == nil, !pause.exists, Date() < deadline {
                    kind = headers.first { app.staticTexts[$0.0].exists }?.1
                    if kind == nil { _ = app.staticTexts.firstMatch.waitForExistence(timeout: 0.5) }
                }
                guard let kind else { break }
                kinds.append(kind)
                if kinds.count <= 3 { shot("card-\(kind)") }
                switch kind {
                case "fill":
                    if !app.buttons["hint-option"].firstMatch.exists { app.buttons["Hint"].tap() }
                    XCTAssertTrue(app.buttons["hint-option"].firstMatch.waitForExistence(timeout: 20), "hint pills didn't appear")
                    var i = 0
                    while !app.buttons["Next"].exists, i < 5 {
                        let options = app.buttons.matching(identifier: "hint-option")
                        (0..<options.count).map { options.element(boundBy: $0) }.first { $0.isEnabled }?.tap()
                        i += 1; _ = app.buttons["Next"].waitForExistence(timeout: 10)
                    }
                case "hangman":
                    for c in "etaoinshrdlucmfwypvbgkjqxz" {
                        if app.buttons["Next"].exists { break }
                        let key = app.buttons["hangman-key-\(c)"]
                        if key.exists, key.isEnabled { key.tap() }
                    }
                default:
                    let word = app.staticTexts["practice-word"].label
                    let field = app.textFields.firstMatch
                    field.tap(); field.typeText("Nobody expected the \(word) to matter this much in the end.")
                    app.buttons["Check"].tap()
                }
                XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 45), "\(kind) didn't finish")
                app.buttons["Next"].tap()
                dismissAlert()
                if pause.waitForExistence(timeout: 2) { break }
            }
            return kinds
        }

        seen = answerUntilPause(max: 16)
        XCTAssertTrue(pause.waitForExistence(timeout: 10), "the session never paused")
        shot("end")
        XCTAssertFalse(seen.isEmpty)
        // The cycle: each kind is followed by the next one in fill → hangman → write (none skipped on a long list)
        let cycle = ["fill", "hangman", "write"]
        for (a, b) in zip(seen, seen.dropFirst()) {
            XCTAssertEqual(cycle[(cycle.firstIndex(of: a)! + 1) % 3], b, "out of cycle: \(seen)")
        }

        let keepGoing = app.buttons["keep-going"]
        XCTAssertTrue(keepGoing.exists, "no Keep going on a long list")
        keepGoing.tap()
        let extra = answerUntilPause(max: 4)
        XCTAssertEqual(extra.count, 3, "Keep going is one cycle of 3: \(extra)")
        XCTAssertTrue(pause.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["+3 more done"].exists, "the light checkpoint didn't show")
        shot("keep-going-checkpoint")
        pause.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 10), "not back on the chooser")
        shot("chooser-done")
    }
}
