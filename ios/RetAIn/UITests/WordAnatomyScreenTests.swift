import XCTest

/// D103 (UX-38): a word with an honest breakdown shows its parts under the headword and a "literally …" line; a word
/// without one (no parts in Etymikon) shows the plain headword. Needs "acquiesce" and "clout" in the signed-in account
/// (the dev account has both; anatomy written by `python -m service.anatomy backfill`). Changes nothing.
/// Screenshots go to $SHOTS_DIR/retain-word-anatomy.
final class WordAnatomyScreenTests: XCTestCase {
    func testAWordShowsHowItIsBuiltAndAWordWithoutPartsDoesNot() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-word-anatomy")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        try open("acquiesce", in: app)
        let parts = app.descendants(matching: .any)["word-anatomy"]
        XCTAssertTrue(parts.waitForExistence(timeout: 10), "no parts under acquiesce")
        XCTAssertTrue(parts.label.hasPrefix("acquiesce, made of:"), "parts label: \(parts.label)")
        let literal = app.staticTexts["word-anatomy-literal"]
        XCTAssertTrue(literal.exists && literal.label.hasPrefix("literally “"), "no literally line")
        XCTAssertLessThan(parts.frame.maxY, literal.frame.minY + 1, "literally line isn't under the parts")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-acquiesce.png"))

        app.navigationBars.buttons.firstMatch.tap()
        try open("clout", in: app)
        XCTAssertTrue(app.staticTexts["clout"].waitForExistence(timeout: 10), "clout's card didn't open")
        XCTAssertFalse(app.descendants(matching: .any)["word-anatomy"].exists, "clout has no parts to show")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-clout-plain.png"))
    }

    private func open(_ word: String, in app: XCUIApplication) throws {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "search bar not shown")
        field.tap()
        if let v = field.value as? String, !v.isEmpty, v != field.placeholderValue {
            field.buttons["Clear text"].firstMatch.tap()
        }
        field.typeText(word); sleep(1)
        let row = app.cells.containing(.staticText, identifier: word).firstMatch
        guard row.waitForExistence(timeout: 10) else { throw XCTSkip("no \"\(word)\" in this account") }
        row.tap()
    }
}
