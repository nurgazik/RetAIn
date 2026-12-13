import XCTest

/// D81: a card with more than 5 meanings shows the first 5, then "Show all N meanings"; the buttons are within
/// one swipe. Needs "undercut" (17 meanings) in the signed-in account (the dev account has it). Changes nothing
/// (opening the card records a look-up, as any card does). Screenshots go to $SHOTS_DIR/retain-long-card.
final class LongCardScreenTests: XCTestCase {
    func testLongCardShowsFiveMeaningsThenAll() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "search bar not shown")
        field.tap(); field.typeText("undercut"); sleep(1)
        let row = app.cells.containing(.staticText, identifier: "undercut").firstMatch
        guard row.waitForExistence(timeout: 10) else { throw XCTSkip("no \"undercut\" in this account") }
        row.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-long-card")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let showAll = app.buttons["show-all-meanings"]
        XCTAssertTrue(showAll.waitForExistence(timeout: 10), "no Show all on a 17-meaning card")
        XCTAssertEqual(showAll.label, "Show all 17 meanings")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-card-top.png"))
        let watch = app.buttons["see-it-in-action"], delete = app.buttons["delete-word"]
        if !delete.isHittable { app.swipeUp() }
        XCTAssertTrue(watch.isHittable && delete.isHittable, "the buttons aren't within one swipe")
        XCTAssertLessThan(showAll.frame.maxY, watch.frame.minY, "Show all isn't above the buttons")
        let last = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@",   // meaning 17; its label
                                                         "Having the parts in relief cut under.")).firstMatch   // follows (D93)
        XCTAssertFalse(last.exists, "meaning 17 shown before Show all")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-buttons.png"))

        showAll.tap()
        XCTAssertTrue(last.waitForExistence(timeout: 5), "Show all didn't show meaning 17")
        XCTAssertFalse(showAll.exists, "Show all still there after expanding")
        for _ in 0..<6 where !last.isHittable { app.swipeUp() }
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "3-all-meanings.png"))
    }
}
