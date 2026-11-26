import XCTest
@testable import RetAIn

/// XP (D76): the Profile's best-day line and the counter's numbers.
final class PointsTests: XCTestCase {
    private func points(today: Int, best: Points.Best?, day: String = "2026-11-21") -> Points {
        Points(day: day, today: today, best: best, week: 0, total: 0)
    }

    func testBestDayShowsItsOwnCalendarDateInAnyTimeZone() {
        let saved = NSTimeZone.default
        defer { NSTimeZone.default = saved }
        for tz in ["America/Los_Angeles", "Asia/Bishkek", "UTC"] {
            NSTimeZone.default = TimeZone(identifier: tz)!
            let line = ProfileView.best(points(today: 0, best: .init(day: "2026-11-01", xp: 96)))
            XCTAssertTrue(line.hasPrefix("96 · ") && line.contains("1") && !line.contains("31"), "\(tz): \(line)")
        }
    }

    func testBestDayTodayAndNothingYet() {
        XCTAssertEqual(ProfileView.best(points(today: 40, best: .init(day: "2026-11-21", xp: 40))), "40 · today")
        XCTAssertEqual(ProfileView.best(points(today: 0, best: nil)), "0")
    }

    func testAnswerRepliesDecodeWithAndWithoutPoints() throws {
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase
        let with = #"{"kind":"write","verdict":"natural","reason":null,"fix":null,"meanings":[],"points":{"day":"2026-11-21","today":22,"best":{"day":"2026-11-01","xp":96},"week":30,"total":505}}"#
        XCTAssertEqual(try d.decode(WriteResult.self, from: Data(with.utf8)).points?.today, 22)
        let without = #"{"won":true,"wrong":1,"word":"acumen"}"#                 // a server from before D76
        XCTAssertNil(try d.decode(HangmanResult.self, from: Data(without.utf8)).points)
    }
}
