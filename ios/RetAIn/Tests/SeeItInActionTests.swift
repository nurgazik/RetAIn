import XCTest
@testable import RetAIn

/// "See it in action" (D75): PlayPhrase's search link and the reel's word order.
final class SeeItInActionTests: XCTestCase {
    func testPlayPhraseLinkEncodesTheWord() {
        XCTAssertEqual(SeeItInActionView.playPhraseURL("ensnare").absoluteString,
                       "https://www.playphrase.me/#/search?q=ensnare&language=en")   // the founder's real search
        XCTAssertEqual(SeeItInActionView.playPhraseURL(" give up ").absoluteString,
                       "https://www.playphrase.me/#/search?q=give%20up&language=en")
        XCTAssertEqual(SeeItInActionView.playPhraseURL("o'clock").absoluteString,
                       "https://www.playphrase.me/#/search?q=o%27clock&language=en")
        XCTAssertEqual(SeeItInActionView.playPhraseURL("café").absoluteString,
                       "https://www.playphrase.me/#/search?q=caf%C3%A9&language=en")
        XCTAssertEqual(SeeItInActionView.playPhraseURL("rock & roll").absoluteString,   // "&" can't end the query
                       "https://www.playphrase.me/#/search?q=rock%20%26%20roll&language=en")
    }

    func testTodaysWordsComeFirstThenTheRestAToZ() {
        let a = PracticeItem.Attempt(correct: 1, verdict: nil, reason: nil, fix: nil, answer: "x")
        let practice = [
            PracticeItem(wordId: 3, word: "temerity", definition: "d", box: 0, fill: nil, attempts: .init(fill: a), status: "learning"),
            PracticeItem(wordId: 1, word: "acumen", definition: "d", box: 0, fill: nil, attempts: .init(), status: "retained")]
        func word(_ id: Int, _ w: String, _ status: String = "learning") -> Word {
            Word(id: id, word: w, pos: nil, definition: "d", status: status, added: "2026-11-01")
        }
        let reel = SeeItInActionView.reel(practice, [word(5, "uncouth"), word(3, "temerity"), word(4, "Adversity"),
                                                     word(6, "pervasive", "retained")])
        XCTAssertEqual(reel.map(\.word), ["temerity", "Adversity", "uncouth"])  // retained words left out, no repeats
    }
}
