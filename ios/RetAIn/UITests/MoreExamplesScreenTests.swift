import XCTest

/// The word card shows one example per meaning; "N more examples" (a link with a chevron) opens the rest in
/// place and then goes away. Screenshots go to $SHOTS_DIR/retain-more-examples. Changes nothing.
final class MoreExamplesScreenTests: XCTestCase {
    func testMoreExamplesOpenInPlace() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-more-examples")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let first = app.cells.element(boundBy: 2)  // 0: the Add row, 1: the section header
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        first.tap()

        let more = app.buttons["more-examples"].firstMatch
        guard more.waitForExistence(timeout: 10) else { throw XCTSkip("the first word has no meaning with 2+ examples") }
        let before = app.buttons.matching(identifier: "more-examples").count
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-collapsed.png"))
        more.tap()
        XCTAssertEqual(app.buttons.matching(identifier: "more-examples").count, before - 1, "the link didn't go away once opened")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-open.png"))
    }
}
