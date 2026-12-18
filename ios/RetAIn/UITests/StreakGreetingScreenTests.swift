import XCTest

/// D104: the daily streak greeting. Launched with made-up stats (`-streakDemo`), so it doesn't depend on the account's
/// real streak; the simulator never greets otherwise (other UI tests aren't covered by it). Changes nothing.
/// Screenshots go to $SHOTS_DIR/retain-streak-greeting.
final class StreakGreetingScreenTests: XCTestCase {
    private func launch(_ demo: String) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-streakDemo", demo]
        if let token = ProcessInfo.processInfo.environment["RETAIN_DEV_TOKEN"] { app.launchArguments += ["-devToken", token] }
        app.launch()
        guard app.descendants(matching: .any)["streak-greeting"].waitForExistence(timeout: 10)
            || app.tabBars.buttons["Practice"].exists else { throw XCTSkip("not signed in on this simulator") }
        return app
    }

    private func shot(_ app: XCUIApplication, _ name: String) {
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-streak-greeting")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: name + ".png"))
    }

    func testAStreakSaysWhatTodayNeedsAndLetsGoOpensPractice() throws {
        let app = try launch("normal")
        XCTAssertTrue(app.descendants(matching: .any)["streak-greeting"].exists, "no greeting")
        XCTAssertTrue(app.otherElements["12 day streak"].exists || app.descendants(matching: .any)["12 day streak"].exists,
                      "flame doesn't say 12")
        XCTAssertEqual(app.staticTexts["streak-message"].label, "Practise to make it 13.")
        // Yesterday is the streak's last day; today waits (dashed) until something counts.
        let today = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'streak-day-' AND value == 'today'"))
        XCTAssertEqual(today.count, 1, "today isn't marked once")
        XCTAssertEqual(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'streak-day-' AND value == 'streak'")).count
                       >= 1, true, "no streak days")
        XCTAssertFalse(app.buttons["streak-next"].isEnabled, "can browse past this month")
        shot(app, "1-normal")
        app.buttons["streak-go"].tap()
        XCTAssertFalse(app.descendants(matching: .any)["streak-greeting"].waitForExistence(timeout: 2), "greeting stayed")
        XCTAssertTrue(app.tabBars.buttons["Practice"].isSelected, "Let's go didn't land on Practice")
    }

    func testALostStreakIsKind() throws {
        let app = try launch("lost")
        XCTAssertEqual(app.staticTexts["streak-message"].label, "Start a new streak today.")
        XCTAssertTrue(app.descendants(matching: .any)["0 day streak"].exists, "flame doesn't say 0")
        shot(app, "2-lost")
    }

    func testTodayAlreadyCounts() throws {
        let app = try launch("counted")
        XCTAssertEqual(app.staticTexts["streak-message"].label, "You read today, so your streak continues.")
        XCTAssertEqual(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'streak-day-' AND value == 'today'")).count,
                       0, "today still dashed after it counted")
        shot(app, "3-counted")
    }
}
