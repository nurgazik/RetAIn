import XCTest

/// Walks the exercise screens inside today's practice (D85, D86) on the simulator (signed in with the dev token by
/// the unit tests, against the local service) and saves a screenshot per screen to /tmp/retain-practice/.
/// A fill-in with the Hint (D58) and the solved word's card (D65); leaving mid-session and continuing; a fill-in with a
/// wrong typed try; a sentence; a hangman game (D69).
final class PracticeScreenTests: XCTestCase {
    private let out = URL(fileURLWithPath: "/tmp/retain-practice")

    func testPracticeSessionScreens() throws {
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

        // A fill-in with the Hint: a pill counts like typing (D58); the solved word opens its card (D65)
        guard app.goToPracticeCard("fill") else { throw XCTSkip("no fill-in came up") }
        shot("fill")
        let pill = app.buttons["hint-option"].firstMatch
        if !pill.exists { app.buttons["Hint"].tap() }
        XCTAssertTrue(pill.waitForExistence(timeout: 20), "hint pills didn't appear")
        shot("hint")
        var i = 0
        while !app.buttons["Next"].exists, i < 5 {  // wrong pills stay on the card: try the next
            let options = app.buttons.matching(identifier: "hint-option")
            (0..<options.count).map { options.element(boundBy: $0) }.first { $0.isEnabled }?.tap()
            i += 1
            if i == 1, !app.buttons["Next"].waitForExistence(timeout: 10) { shot("wrong-pill") }
        }
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 20))
        shot("fill-result")
        app.descendants(matching: .any)["solved-word"].tap()
        XCTAssertTrue(app.buttons["Mark as retained"].waitForExistence(timeout: 15), "word card didn't open")
        shot("word-card")
        app.swipeDown(velocity: .fast)
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 5))
        app.buttons["Next"].tap()
        app.dismissReminderOffer()

        // Leave mid-session (on the next card, or on a checkpoint when the account is past 15 today): the tab offers
        // Continue (or Keep going), and the session picks up where it was
        _ = app.practiceCard(timeout: 30)
        app.navigationBars.buttons.firstMatch.tap()
        let start = app.buttons["session-start"]
        XCTAssertTrue(start.waitForExistence(timeout: 5), "not back on the tab")
        XCTAssertTrue(start.label.hasPrefix("Continue") || start.label == "Keep going", "no Continue: \(start.label)")
        shot("tab-continue")

        // A sentence, then a hangman game, then a fill-in with a wrong typed try (the cycle brings each round)
        guard app.goToPracticeCard("write") else { throw XCTSkip("no sentence came up") }
        shot("write")
        app.answerPracticeCard("write")
        guard app.goToPracticeCard("hangman") else { throw XCTSkip("no hangman came up") }
        shot("hangman")
        for (n, c) in "etaoinshrdlucmfwypvbgkjqxz".enumerated() {  // most common letters first
            if app.buttons["Next"].exists { break }
            let key = app.buttons["hangman-key-\(c)"]
            if key.exists, key.isEnabled { key.tap() }
            if n == 3 { shot("hangman-playing") }
        }
        XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 15), "hangman didn't end")
        shot("hangman-result")
        app.buttons["Next"].tap()
        app.dismissReminderOffer()

        guard app.goToPracticeCard("fill") else { throw XCTSkip("no second fill-in came up") }
        let field = app.textFields["fill-input"]  // D65: typing goes into the gap (focused on arrival)
        field.typeText("gu")
        shot("typing")
        field.typeText("ess")
        app.buttons["Check"].tap()
        // A wrong try: the verdict and Try again, no Check (retain-033 "B", 2026-12-18)
        XCTAssertTrue(app.descendants(matching: .any)["fill-wrong"].waitForExistence(timeout: 20), "no Not quite verdict")
        XCTAssertFalse(app.buttons["Check"].exists, "Check still showing under the verdict")
        shot("wrong-try")
        app.buttons["Try again"].tap()
        XCTAssertTrue(app.buttons["Check"].waitForExistence(timeout: 5), "Try again didn't bring back typing")
        shot("try-again")
        app.answerPracticeCard("fill")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(start.waitForExistence(timeout: 5), "back on the tab")
        shot("tab-end")
    }
}
