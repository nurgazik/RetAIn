import XCTest

/// "Use it or explain it": with the keyboard up, the field and Check stay in view (2026-11-16).
/// Reached through today's practice (D86). Screenshots go to $SHOTS_DIR/retain-write-keyboard.
final class WriteKeyboardScreenTests: XCTestCase {
    func testTheFieldStaysAboveTheKeyboard() throws {
        let app = XCUIApplication()
        app.launch()
        guard app.openPractice() else { throw XCTSkip("not signed in on this simulator") }
        guard app.goToPracticeCard("write") else { throw XCTSkip("no sentence came up") }
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 30))
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-write-keyboard")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        sleep(1)  // the keyboard and any scroll finish animating
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-keyboard-up.png"))
        field.typeText("Despite the adversity she faced in her first year abroad, she kept going and")
        sleep(1)
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-typing.png"))
        let kb = app.keyboards.firstMatch.frame
        XCTAssertLessThanOrEqual(field.frame.maxY, kb.minY, "the field is under the keyboard")
        XCTAssertLessThanOrEqual(app.buttons["Check"].frame.maxY, kb.minY, "Check is under the keyboard")
    }
}
