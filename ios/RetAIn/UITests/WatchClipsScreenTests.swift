import XCTest

/// "See it in action" on the word card (D75): the button sits above Mark retained · Delete, which split the
/// width; it opens PlayPhrase in the in-app browser and closing comes back to the card. Changes nothing.
/// Screenshots go to $SHOTS_DIR/retain-see-it-in-action.
final class WatchClipsScreenTests: XCTestCase {
    func testTheWordCardOpensClips() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let menu = app.buttons["words-filter"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.tap(); app.buttons["Retaining"].tap(); sleep(1)
        let first = app.cells.element(boundBy: 2)  // 0: the Add row, 1: the section header
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        first.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-see-it-in-action")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let watch = app.buttons["see-it-in-action"]
        let retain = app.buttons["Mark as retained"], delete = app.buttons["delete-word"]
        XCTAssertTrue(watch.waitForExistence(timeout: 10), "no See it in action on the card")
        if !retain.isHittable { app.swipeUp() }
        XCTAssertTrue(retain.exists && delete.exists)
        XCTAssertLessThan(watch.frame.maxY, retain.frame.minY, "See it in action isn't above the status buttons")
        XCTAssertEqual(retain.frame.width, delete.frame.width, accuracy: 2, "Mark as retained and Delete don't split 50/50")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-word-card.png"))

        watch.tap()
        // SFSafariViewController's own close button: "Done" while loading, an ✕ ("Close") once the page is up
        let names = ["Done", "Close"]
        let close = app.buttons.matching(NSPredicate(format: "label IN %@ OR identifier IN %@", names, names)).firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 15), "the in-app browser didn't open")
        sleep(4)   // let PlayPhrase load for the screenshot
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-playphrase.png"))
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(watch.waitForExistence(timeout: 5), "closing didn't come back to the card")
    }
}
