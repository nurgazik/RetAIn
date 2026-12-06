import XCTest

/// D90 rarity on the word card: only the reading-distance icon shows; tapping it opens the four-band legend
/// in a popover (not a sheet), and tapping outside closes it, back on the card. Changes nothing.
/// Screenshots go to $SHOTS_DIR/retain-rarity-legend.
final class RarityLegendScreenTests: XCTestCase {
    func testTheIconOpensTheLegend() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-rarity-legend")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let first = app.cells.element(boundBy: 2)  // 0: the Add row, 1: the section header
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "0-list.png"))   // the icon replaces the dots
        first.tap()

        let icon = app.buttons["rarity"]
        XCTAssertTrue(icon.waitForExistence(timeout: 10), "no rarity icon on the card")
        XCTAssertGreaterThanOrEqual(icon.frame.width, 44, "the icon's tap area is under 44 pt")
        XCTAssertFalse(app.staticTexts["How often you'd meet it"].exists, "the legend shows before the tap")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-card.png"))

        icon.tap()
        let title = app.staticTexts["How often you'd meet it"]
        XCTAssertTrue(title.waitForExistence(timeout: 5), "tapping the icon didn't open the legend")
        for band in ["common", "occasional", "uncommon", "rare"] {
            XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", band)).firstMatch.exists, "the legend is missing \(band)")
        }
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-legend.png"))

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95)).tap()   // outside the popover
        XCTAssertTrue(icon.waitForExistence(timeout: 5))
        XCTAssertFalse(title.waitForExistence(timeout: 2), "tapping outside didn't close the legend")
    }
}
