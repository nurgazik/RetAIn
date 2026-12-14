import XCTest

/// XP (D76): Today's shuffle card shows today's XP against the best day (the founder's frame, 2026-12-14; inside
/// exercises the score sits by the highlighter stroke, no chip anywhere), Profile has the numbers, and Settings opens
/// from Profile. Read-only.
/// Screenshots in /tmp/retain-points/.
final class PointsScreenTests: XCTestCase {
    private let out = URL(fileURLWithPath: "/tmp/retain-points")

    func testCardShowsXPAndProfileHasNumbers() throws {
        let app = XCUIApplication()
        app.launch()
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        func shot(_ name: String) { try? app.screenshot().pngRepresentation.write(to: out.appending(path: "\(name).png")) }
        let practice = app.tabBars.buttons["Practice"]
        guard practice.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        practice.tap()
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }

        let xp = app.descendants(matching: .any)["session-xp"]
        XCTAssertTrue(xp.waitForExistence(timeout: 30), "no XP on Today's shuffle")
        let loaded = NSPredicate(format: "label CONTAINS 'XP today'")
        expectation(for: loaded, evaluatedWith: xp)
        waitForExpectations(timeout: 30)
        XCTAssertFalse(app.buttons["points-chip"].exists, "the XP chip is back on the Practice tab")
        shot("1-practice-card")

        app.tabBars.buttons["Profile"].tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10), "Profile didn't open")
        for row in ["Today", "Best day", "This week", "All time", "Perfect days", "Current streak", "Longest", "Days practised"] {
            XCTAssertTrue(app.staticTexts[row].waitForExistence(timeout: 10), "Profile is missing \(row)")
        }
        sleep(1); shot("2-profile")

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.switches["Daily reminder at 7 pm"].exists)
        shot("3-settings")
    }
}
