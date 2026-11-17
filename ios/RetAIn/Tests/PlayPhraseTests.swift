import XCTest
@testable import RetAIn

/// "See it in action" (D75): PlayPhrase's search link for a word.
final class PlayPhraseTests: XCTestCase {
    func testTheSearchLinkEncodesTheWord() {
        XCTAssertEqual(PlayPhrase.searchURL("ensnare").absoluteString,
                       "https://www.playphrase.me/#/search?q=ensnare&language=en")   // the founder's real search
        XCTAssertEqual(PlayPhrase.searchURL(" give up ").absoluteString,
                       "https://www.playphrase.me/#/search?q=give%20up&language=en")
        XCTAssertEqual(PlayPhrase.searchURL("o'clock").absoluteString,
                       "https://www.playphrase.me/#/search?q=o%27clock&language=en")
        XCTAssertEqual(PlayPhrase.searchURL("café").absoluteString,
                       "https://www.playphrase.me/#/search?q=caf%C3%A9&language=en")
        XCTAssertEqual(PlayPhrase.searchURL("rock & roll").absoluteString,   // "&" can't end the query
                       "https://www.playphrase.me/#/search?q=rock%20%26%20roll&language=en")
    }
}
