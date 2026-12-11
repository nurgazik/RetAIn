import XCTest

/// D96: a typo both spelling judges agree on is saved as the real word, and its card says what was typed.
/// Live server (two model calls, ~$0.00005). Ends with the word deleted, as it started.
/// Screenshot in /tmp/retain-add-typo/.
final class AddMisspellingScreenTests: XCTestCase {
    private let typed = "camaraderi", meant = "camaraderie"

    func testATypoIsSavedAsTheRealWordWithYouTyped() throws {
        let app = XCUIApplication()
        app.launch()
        let out = URL(fileURLWithPath: "/tmp/retain-add-typo")
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        tab.tap()

        let field = app.textFields["Add new word"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap(); field.typeText(typed)
        app.buttons["Add"].tap()

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap(); search.typeText(meant)
        let row = app.buttons["word-\(meant)"]
        XCTAssertTrue(row.waitForExistence(timeout: 15), "the corrected word isn't listed")
        XCTAssertFalse(app.buttons["word-\(typed)"].exists, "the typo was saved as typed")
        row.tap()
        XCTAssertTrue(app.staticTexts["you typed “\(typed)”"].waitForExistence(timeout: 10), "no “you typed” line")
        try? app.screenshot().pngRepresentation.write(to: out.appending(path: "card.png"))

        XCTAssertTrue(app.buttons["delete-word"].waitForExistence(timeout: 5))
        app.buttons["delete-word"].tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 10), "deleted word still listed")
    }
}
