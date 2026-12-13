import XCTest

/// Practice is one session now (D86): a test reaches a given exercise by starting today's practice and answering
/// cards (any answer will do) until that kind comes up. Shared by the practice UI tests.
extension XCUIApplication {
    static let practiceCards: [(header: String, kind: String)] =
        [("exercise-header-fill", "fill"), ("exercise-header-hangman", "hangman"), ("exercise-header-write", "write")]

    /// Opens the Practice tab and waits for today's practice card; false when this simulator isn't signed in.
    func openPractice() -> Bool {
        let tab = tabBars.buttons["Practice"]
        guard tab.waitForExistence(timeout: 10) else { return false }
        tab.tap()
        dismissReminderOffer()
        return buttons["session-start"].waitForExistence(timeout: 60)
    }

    func dismissReminderOffer() {
        if alerts.firstMatch.waitForExistence(timeout: 1) { alerts.buttons["Not now"].tap() }
    }

    /// The kind of card on screen ("fill" | "hangman" | "write"), waiting for one; nil at a pause (end screen or
    /// checkpoint) or after `timeout`.
    func practiceCard(timeout: TimeInterval = 45) -> String? {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let k = Self.practiceCards.first(where: { staticTexts[$0.header].exists })?.kind { return k }
            if buttons["session-finish"].exists { return nil }
            _ = staticTexts.firstMatch.waitForExistence(timeout: 0.5)
        }
        return nil
    }

    /// Answers the card on screen with whatever is quickest (a hint pill, common letters, a stock sentence), then Next.
    func answerPracticeCard(_ kind: String) {
        switch kind {
        case "fill":
            if !buttons["hint-option"].firstMatch.exists { buttons["Hint"].tap() }
            _ = buttons["hint-option"].firstMatch.waitForExistence(timeout: 20)
            var i = 0
            while !buttons["Next"].exists, i < 5 {  // wrong pills stay on the card: try the next
                let options = buttons.matching(identifier: "hint-option")
                (0..<options.count).map { options.element(boundBy: $0) }.first { $0.isEnabled }?.tap()
                i += 1; _ = buttons["Next"].waitForExistence(timeout: 10)
            }
        case "hangman":
            for c in "etaoinshrdlucmfwypvbgkjqxz" {
                if buttons["Next"].exists { break }
                let key = buttons["hangman-key-\(c)"]
                if key.exists, key.isEnabled { key.tap() }
            }
        default:
            let word = staticTexts["practice-word"].label
            let field = textFields.firstMatch
            field.tap(); field.typeText("Nobody expected the \(word) to matter this much in the end.")
            buttons["Check"].tap()
        }
        _ = buttons["Next"].waitForExistence(timeout: 45)
        buttons["Next"].tap()
        dismissReminderOffer()
    }

    /// From the Practice tab or inside the session: answers cards until one of `kind` is on screen (Keep going at a
    /// pause). False if it doesn't come up within `maxCards`.
    func goToPracticeCard(_ kind: String, maxCards: Int = 6) -> Bool {
        if buttons["session-start"].exists { buttons["session-start"].tap() }
        for _ in 0..<maxCards {
            if let k = practiceCard() {
                if k == kind { return true }
                answerPracticeCard(k)
            } else if buttons["keep-going"].exists {
                buttons["keep-going"].tap()
            } else {
                return false
            }
        }
        return practiceCard(timeout: 5) == kind
    }
}
