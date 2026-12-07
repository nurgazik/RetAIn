import XCTest

/// D92: a similar word on the card opens a popover with its meaning, rarity, an example (written on first tap,
/// option A) and "Retain it" (D93). Doesn't tap it, so it saves nothing; the first run may write the
/// shared card's examples (one model call, ~$0.0001). Uses the dev account's "acquiesce" (similar: submit).
/// Screenshots go to $SHOTS_DIR/retain-synonyms.
final class SynonymPopoverScreenTests: XCTestCase {
    func testASimilarWordOpensItsMeaning() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-synonyms")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap(); search.typeText("acquiesce")
        let hit = app.cells.containing(NSPredicate(format: "label CONTAINS 'acquiesce'")).firstMatch
        guard hit.waitForExistence(timeout: 10) else { throw XCTSkip("acquiesce isn't saved on this account") }
        hit.tap()

        let pill = app.buttons["synonym-submit"]
        XCTAssertTrue(pill.waitForExistence(timeout: 10), "no similar-word pill")
        XCTAssertGreaterThanOrEqual(pill.frame.height, 28)
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-card.png"))
        pill.tap()

        XCTAssertTrue(app.otherElements["synonym-popover"].waitForExistence(timeout: 5) ||
                      app.staticTexts["submit"].waitForExistence(timeout: 5), "the popover didn't open")
        let cta = app.buttons["Retain it"], saved = app.staticTexts["Already retaining"]
        XCTAssertTrue(cta.waitForExistence(timeout: 10) || saved.exists, "no Retain it button or 'Already retaining'")
        XCTAssertFalse(app.staticTexts["Writing an example…"].waitForExistence(timeout: 1) &&
                       app.staticTexts["Writing an example…"].waitForNonExistence(timeout: 20) == false,
                       "the example never arrived")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-popover.png"))

        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap()   // outside: closes, nothing saved
        XCTAssertTrue(pill.waitForExistence(timeout: 5))
    }
}
