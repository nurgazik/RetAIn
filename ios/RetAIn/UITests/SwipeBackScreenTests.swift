import XCTest

/// The system edge swipe goes back (2026-11-16): out of today's practice to the Practice tab (D86), and from a word's
/// card to the Words list. Practice became a real pushed screen for this; word cards always were.
final class SwipeBackScreenTests: XCTestCase {
    private func swipeFromLeftEdge(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)))
    }

    func testSwipeBackFromTheSession() throws {
        let app = XCUIApplication()
        app.launch()
        guard app.openPractice() else { throw XCTSkip("not signed in on this simulator") }
        let start = app.buttons["session-start"]
        start.tap()
        XCTAssertNotNil(app.practiceCard(timeout: 30), "the session didn't open on a card")
        swipeFromLeftEdge(app)
        XCTAssertTrue(start.waitForExistence(timeout: 5) && start.isHittable, "edge swipe didn't go back to the tab")
        start.tap()   // and back in again: the session opens on a card
        XCTAssertNotNil(app.practiceCard(timeout: 30), "the session didn't open again")
        app.navigationBars.buttons.firstMatch.tap()   // the system back button
        XCTAssertTrue(start.waitForExistence(timeout: 5) && start.isHittable, "back button didn't go back")
    }

    func testSwipeBackFromAWordCard() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        tab.tap()
        let row = app.collectionViews.buttons.element(boundBy: 1)  // 0 is "Add"; 1 the first word
        XCTAssertTrue(row.waitForExistence(timeout: 20), "Words list didn't load")
        row.tap()
        let onCard = app.buttons["note-add"].waitForExistence(timeout: 10) || app.staticTexts["note-text"].exists
        XCTAssertTrue(onCard, "card didn't open")
        swipeFromLeftEdge(app)
        XCTAssertTrue(row.waitForExistence(timeout: 5) && row.isHittable, "edge swipe didn't go back to the list")
        XCTAssertFalse(app.buttons["note-add"].exists || app.staticTexts["note-text"].exists, "still on the card")
    }

    /// Fill-in's keyboard still comes up by itself when its card arrives in the session.
    func testFillInOpensTheKeyboardOnArrival() throws {
        let app = XCUIApplication()
        app.launch()
        guard app.openPractice() else { throw XCTSkip("not signed in on this simulator") }
        guard app.goToPracticeCard("fill") else { throw XCTSkip("no fill-in came up") }
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3), "the keyboard didn't come up")
    }
}
