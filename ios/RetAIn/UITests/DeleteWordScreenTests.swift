import XCTest

/// D62: add a word, delete it with a swipe, and it's gone from the list; add it again and delete it
/// from its card. First save: search → From the dictionary → preview → Retain it (D94); second: the Add field, which saves at once. Leaves the dev account as it was (the word ends deleted, i.e. hidden).
/// Screenshots in /tmp/retain-delete/.
final class DeleteWordScreenTests: XCTestCase {
    private let out = URL(fileURLWithPath: "/tmp/retain-delete")
    private let word = "perspicacious"

    func testDeleteFromTheListAndFromTheCard() throws {
        let app = XCUIApplication()
        app.launch()
        try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        var shots = 0
        func shot(_ name: String) {
            shots += 1
            try? app.screenshot().pngRepresentation.write(to: out.appending(path: String(format: "%02d-%@.png", shots, name)))
        }
        let tab = app.tabBars.buttons["Words"]
        guard tab.waitForExistence(timeout: 10) else { throw XCTSkip("not signed in on this simulator") }
        tab.tap()
        // Found through search, so it sits at the top: a long A–Z list puts it anywhere, and a row left under
        // the floating search bar or the tab bar can't be swiped.
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap(); search.typeText(word)
        let addRow = app.buttons["dictionary-\(word)"], row = app.buttons["word-\(word)"]
        func retainFromPreview() {
            addRow.tap()
            let retain = app.buttons["Retain it"]
            XCTAssertTrue(retain.waitForExistence(timeout: 15), "no Retain it in the preview")
            shot("preview")
            retain.tap()
            XCTAssertTrue(app.staticTexts["Retaining it"].waitForExistence(timeout: 30), "not retained")
            app.navigationBars.buttons.element(boundBy: 0).tap()   // back to the search
        }
        if !addRow.waitForExistence(timeout: 5), row.exists {  // left saved by an earlier failed run: clear it first
            row.swipeLeft(); app.buttons["Delete"].tap()
        }
        XCTAssertTrue(addRow.waitForExistence(timeout: 10), "no dictionary row for \(word)")
        retainFromPreview()  // saved from search (D63), after its preview (D94)
        XCTAssertTrue(row.waitForExistence(timeout: 20), "word wasn't added")
        row.swipeLeft()
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 5))
        shot("swipe-delete")
        app.buttons["Delete"].tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 10), "deleted word still listed")
        shot("after-delete")

        // Saved again through the Add field: no preview, it saves at once and the field clears (2026-12-07).
        search.tap(); search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: word.count))
        let field = app.textFields["Add new word"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "no Add field")
        field.tap(); field.typeText(word)
        app.buttons["Add"].tap()
        let tick = app.buttons["Added"]
        // The tick lasts 1.2 s; waitForExistence polls too slowly to catch it reliably, so check in a tight loop.
        let until = Date().addingTimeInterval(30)
        while !tick.exists, Date() < until {}
        XCTAssertTrue(tick.exists, "no tick on the Add button after saving")
        shot("added-tick")
        XCTAssertFalse(app.buttons["Retain it"].exists, "Add opened a preview")
        XCTAssertTrue(app.buttons["Add"].waitForExistence(timeout: 5), "the tick didn't go back to Add")
        let cleared = expectation(for: NSPredicate(format: "value == %@", "Add new word"), evaluatedWith: field)
        wait(for: [cleared], timeout: 30)   // empty again: saved
        shot("added")
        search.tap(); search.typeText(word)
        XCTAssertTrue(row.waitForExistence(timeout: 20), "word didn't come back")
        row.tap()
        XCTAssertTrue(app.buttons["delete-word"].waitForExistence(timeout: 10))
        shot("card-delete")
        app.buttons["delete-word"].tap()
        XCTAssertTrue(app.navigationBars["Words"].waitForExistence(timeout: 10))  // back on the list
        XCTAssertTrue(row.waitForNonExistence(timeout: 10), "deleted word still listed")
    }
}
