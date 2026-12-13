import XCTest

/// XP (D76): Practice's counter at the top (today against the best day), tapping it opens Profile with the
/// numbers, and Settings opens from Profile. Read-only. Screenshots in /tmp/retain-points/.
final class PointsScreenTests: XCTestCase {
    private let out = URL(fileURLWithPath: "/tmp/retain-points")

    func testCounterOpensProfileAndSettings() throws {
        let app = XCUIApplication()
        app.launch()
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        func shot(_ name: String) { try? app.screenshot().pngRepresentation.write(to: out.appending(path: "\(name).png")) }
        let practice = app.tabBars.buttons["Practice"]
        guard practice.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        practice.tap()
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }

        let chip = app.buttons["points-chip"]
        XCTAssertTrue(chip.waitForExistence(timeout: 30), "no XP counter on Practice")
        let loaded = NSPredicate(format: "label CONTAINS 'XP today'")
        expectation(for: loaded, evaluatedWith: chip)
        waitForExpectations(timeout: 30)   // the numbers arrived, not the "–" placeholder
        shot("1-practice-counter")

        chip.tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10), "the counter didn't open Profile")
        for row in ["Today", "Best day", "This week", "All time", "Current streak", "Longest", "Days practised"] {
            XCTAssertTrue(app.staticTexts[row].waitForExistence(timeout: 10), "Profile is missing \(row)")
        }
        sleep(1); shot("2-profile")

        app.buttons["Settings"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.switches["Daily reminder at 7 pm"].exists)
        shot("3-settings")
    }
}
