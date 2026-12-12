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
}
