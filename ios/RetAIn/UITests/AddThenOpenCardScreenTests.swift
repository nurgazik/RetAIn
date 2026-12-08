import XCTest

/// Save first, write later (2026-12-08): Add saves a word before the model writes its examples. Open its
/// card straight away: the examples arrive on the card (written after the save, or asked for by the card).
/// Ends with the word deleted, as it started. Screenshots in /tmp/retain-add-card/.
final class AddThenOpenCardScreenTests: XCTestCase {
    private let word = "lugubrious"

    func testExamplesArriveOnACardOpenedRightAfterAdding() throws {
        let app = XCUIApplication()
        app.launch()
        let out = URL(fileURLWithPath: "/tmp/retain-add-card")
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        tab.tap()

        let field = app.textFields["Add new word"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap(); field.typeText(word)
        let started = Date()
        app.buttons["Add"].tap()
        let tick = app.buttons["Added"]
        while !tick.exists, Date().timeIntervalSince(started) < 30 {}
        XCTAssertTrue(tick.exists, "no tick after Add")
        print("ADD-TO-TICK \(Date().timeIntervalSince(started))")

        let search = app.searchFields.firstMatch
        search.tap(); search.typeText(word)
        let row = app.buttons["word-\(word)"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "added word not listed")
        row.tap()
        let more = app.buttons["more-examples"]   // shows once a meaning has its examples
        XCTAssertTrue(more.waitForExistence(timeout: 30), "the card's examples never arrived")
        try? app.screenshot().pngRepresentation.write(to: out.appending(path: "card.png"))

        XCTAssertTrue(app.buttons["delete-word"].waitForExistence(timeout: 5))
        app.buttons["delete-word"].tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 10), "deleted word still listed")
    }
}
