import XCTest

/// D97: Explore words opens the discover deck from the Words tab: a card with Skip for now, Retain it and I know it. A short
/// drag springs the card back. Swipes nothing, so it records nothing on the account; the first run may write a
/// shared card's example (one model call, ~$0.0001). Screenshots go to $SHOTS_DIR/retain-explore.
final class ExploreWordsScreenTests: XCTestCase {
    func testExploreWordsOpensTheDeck() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-explore")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let open = app.buttons["explore-words"]
        XCTAssertTrue(open.waitForExistence(timeout: 10), "no Explore words button")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-words.png"))
        open.tap()

        let card = app.descendants(matching: .any)["explore-card"]
        XCTAssertTrue(card.waitForExistence(timeout: 15), "no card in the deck")
        for id in ["explore-skip", "explore-retain", "explore-known", "explore-close"] {
            XCTAssertTrue(app.buttons[id].exists, "missing \(id)")
        }
        _ = app.staticTexts["Writing an example…"].waitForNonExistence(timeout: 20)
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-card.png"))

        let start = card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 50, dy: 0)))   // under the threshold
        XCTAssertTrue(card.waitForExistence(timeout: 2), "a short drag shouldn't swipe the card away")
        for dx in [80.0, -80.0] {   // past half the threshold: the RETAIN / SKIP badge shows while held, then springs back
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: dx, dy: 0)),
                        withVelocity: .slow, thenHoldForDuration: 2.5)
            XCTAssertTrue(card.waitForExistence(timeout: 2), "a held drag under the threshold shouldn't swipe")
        }

        app.buttons["explore-close"].tap()
        XCTAssertTrue(open.waitForExistence(timeout: 5))
    }

    /// The worst case (debug builds' demo deck, `-exploreDemo`: no server calls, nothing recorded): the longest word
    /// and meaning in the pool, three similar words and a full origin. The card stays above the buttons, scrolls to
    /// its last line, and a sideways swipe still deals the next card. Run it on a small screen and a large text size
    /// (`xcrun simctl ui <device> content_size …`); signs in with `-devToken` from TEST_RUNNER_RETAIN_DEV_TOKEN.
    func testLongCardScrollsAndStillSwipes() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-exploreDemo"]
        if let token = ProcessInfo.processInfo.environment["RETAIN_DEV_TOKEN"] { app.launchArguments += ["-devToken", token] }
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-explore-long")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let open = app.buttons["explore-words"]
        for _ in 0..<4 where !open.isHittable { app.swipeUp() }
        open.tap()

        let card = app.descendants(matching: .any)["explore-card"]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "no demo card")
        let scroll = card.scrollViews["explore-card-scroll"], origin = card.staticTexts["explore-origin"]
        let skip = app.buttons["explore-skip"], known = app.buttons["explore-known"]
        XCTAssertTrue(skip.isHittable && known.isHittable, "the buttons aren't on screen")
        XCTAssertLessThanOrEqual(card.frame.maxY, skip.frame.minY + 1, "the card runs into the buttons")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-top.png"))

        for _ in 0..<8 where !(origin.isHittable && origin.frame.maxY <= scroll.frame.maxY + 1) { scroll.swipeUp() }
        XCTAssertTrue(origin.isHittable && origin.frame.maxY <= scroll.frame.maxY + 1, "can't scroll to the origin")
        XCTAssertTrue(card.exists, "scrolling swiped the card away")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-scrolled.png"))

        card.swipeRight()
        XCTAssertTrue(app.staticTexts["lull"].waitForExistence(timeout: 5), "a sideways swipe didn't deal the next card")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "3-next.png"))
    }
}
