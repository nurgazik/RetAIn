import XCTest

/// "See it in action" (D75): the card opens a reel of words, a swipe up moves to the next word, and "Watch
/// clips" opens PlayPhrase in the in-app browser. Screenshots go to $SHOTS_DIR/retain-see-it-in-action.
final class SeeItInActionScreenTests: XCTestCase {
    func testTheReelSwipesAndOpensClips() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Practice"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        tab.tap()
        if app.alerts.firstMatch.waitForExistence(timeout: 3) { app.alerts.buttons["Not now"].tap() }
        let card = app.buttons["see-it-in-action"]
        XCTAssertTrue(card.waitForExistence(timeout: 60), "no See it in action card")
        card.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-see-it-in-action")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let word = app.staticTexts["reel-word"].firstMatch
        XCTAssertTrue(word.waitForExistence(timeout: 20), "reel didn't open")
        let first = visibleWord(app)
        XCTAssertNotNil(first)
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-first-word.png"))

        app.swipeUp()
        sleep(1)
        let second = visibleWord(app)
        XCTAssertNotNil(second)
        XCTAssertNotEqual(first, second, "swipe up didn't move to the next word")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-next-word.png"))

        let watch = app.buttons.matching(identifier: "watch-clips").allElementsBoundByIndex.first { $0.isHittable }
        XCTAssertNotNil(watch, "no Watch clips button on screen")
        watch?.tap()
        // SFSafariViewController's own close button: "Done" while loading, an ✕ ("Close") once the page is up
        let names = ["Done", "Close"]
        let close = app.buttons.matching(NSPredicate(format: "label IN %@ OR identifier IN %@", names, names)).firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 15), "the in-app browser didn't open")
        sleep(4)   // let PlayPhrase load for the screenshot
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "3-playphrase.png"))
        XCTAssertTrue(close.waitForExistence(timeout: 5))
        close.tap()
        XCTAssertTrue(app.buttons.matching(identifier: "watch-clips").firstMatch.waitForExistence(timeout: 5),
                      "Done didn't come back to the reel")
    }

    /// The word on the page that fills the screen now.
    private func visibleWord(_ app: XCUIApplication) -> String? {
        app.staticTexts.matching(identifier: "reel-word").allElementsBoundByIndex.first { $0.isHittable }?.label
    }
}
