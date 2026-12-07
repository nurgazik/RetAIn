import XCTest

/// GIFs on the word card (D80): GIPHY's row sits at the end of the card, after the buttons and credits, with
/// "Powered By GIPHY". Needs Secrets.xcconfig's key and the network. Screenshots go to $SHOTS_DIR/retain-word-gifs.
final class WordGifsScreenTests: XCTestCase {
    func testTheWordCardShowsGifs() throws {
        let app = XCUIApplication()
        app.launch()
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        if app.alerts.firstMatch.waitForExistence(timeout: 2) { app.alerts.buttons["Not now"].tap() }
        tab.tap()
        let menu = app.buttons["words-filter"]
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.tap(); app.buttons["Retaining"].tap(); sleep(1)
        let first = app.cells.element(boundBy: 2)  // 0: the Add row, 1: the section header
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        first.tap()
        let dir = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-word-gifs")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let watch = app.buttons["see-it-in-action"]
        XCTAssertTrue(watch.waitForExistence(timeout: 10), "the word card didn't open")
        let gifs = app.descendants(matching: .any)["word-gifs"]
        for _ in 0..<4 where !(gifs.exists && gifs.isHittable) { app.swipeUp() }
        XCTAssertTrue(gifs.waitForExistence(timeout: 15), "no GIF row on the card (key missing, or GIPHY returned nothing)")
        XCTAssertTrue(app.staticTexts["Powered By GIPHY"].exists, "GIPHY's attribution is missing")
        XCTAssertGreaterThan(gifs.frame.minY, watch.frame.maxY, "the GIFs aren't after the card's buttons")
        sleep(3)   // let the GIFs load and play for the screenshot
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-word-card-gifs.png"))
        usleep(700_000)   // a second frame: the GIFs should have moved (compare the two by eye)
        try? gifs.screenshot().pngRepresentation.write(to: dir.appending(path: "2-gifs-a.png"))
        usleep(700_000)
        try? gifs.screenshot().pngRepresentation.write(to: dir.appending(path: "3-gifs-b.png"))
    }
}
