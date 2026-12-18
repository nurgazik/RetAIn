import XCTest

/// Hangman shows the user's note with the word blanked in its clue card from the start; the hint adds the sentence
/// (2026-11-16; note out of the hint 2026-12-18, retain-032 "B"). Run with notes on the dev
/// account's words; screenshots go to $SHOTS_DIR/retain-hangman-note. Cards are reached through today's practice (D86).
final class HangmanNoteScreenTests: XCTestCase {
    private var dir: URL {
        let d = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHOTS_DIR"] ?? NSTemporaryDirectory())
            .appending(path: "retain-hangman-note")
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d
    }

    func testTheNoteShowsBeforeTheHintAndTheHintAddsTheSentence() throws {
        let app = XCUIApplication()
        app.launch()
        guard app.openPractice() else { throw XCTSkip("not signed in on this simulator") }
        guard app.goToPracticeCard("hangman") else { throw XCTSkip("no hangman came up") }
        let hint = app.buttons["hangman-hint"]
        XCTAssertTrue(hint.waitForExistence(timeout: 30), "no hint button")
        let note = app.otherElements["practice-note"].exists ? app.otherElements["practice-note"] : app.staticTexts["practice-note"]
        XCTAssertTrue(note.waitForExistence(timeout: 5), "note not shown before the hint")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "1-before-hint.png"))
        hint.tap()
        let sentence = app.descendants(matching: .any)["hangman-sentence"]
        XCTAssertTrue(sentence.waitForExistence(timeout: 5), "sentence not shown with the hint")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "2-hint-with-sentence.png"))
    }

    func testFillInShowsTheNoteUnderTheMeaning() throws {
        let app = XCUIApplication()
        app.launch()
        guard app.openPractice() else { throw XCTSkip("not signed in on this simulator") }
        guard app.goToPracticeCard("fill") else { throw XCTSkip("no fill-in came up") }
        let note = app.otherElements["practice-note"].exists ? app.otherElements["practice-note"] : app.staticTexts["practice-note"]
        XCTAssertTrue(note.waitForExistence(timeout: 30), "note not shown on the fill-in")
        try? app.screenshot().pngRepresentation.write(to: dir.appending(path: "3-fill-with-note.png"))
    }
}
