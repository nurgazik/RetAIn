import XCTest
@testable import RetAIn

/// GIFs on the word card (D80): GIPHY's search link and reading its reply.
final class GiphyTests: XCTestCase {
    func testTheSearchAsksForTheTop3AtRatingG() throws {
        let url = try XCTUnwrap(Giphy.searchURL(" give up ", key: "k123"))
        let c = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false))
        XCTAssertEqual(c.host, "api.giphy.com")
        XCTAssertEqual(c.path, "/v1/gifs/search")
        let q = Dictionary(uniqueKeysWithValues: (c.queryItems ?? []).map { ($0.name, $0.value ?? "") })
        XCTAssertEqual(q, ["api_key": "k123", "q": "give up", "limit": "3", "rating": "g", "lang": "en"])
        XCTAssertTrue(url.absoluteString.contains("q=give%20up"))
    }

    func testNoKeyMeansNoSearch() {
        XCTAssertNil(Giphy.searchURL("jubilant", key: ""))
    }

    /// The shape of a real reply (checked 2026-11-30): sizes are strings; GIPHY's order is kept; a GIF without the
    /// fixed_height rendition is skipped; the alt text falls back to the title.
    func testTheReplyKeepsGiphysOrder() throws {
        let json = """
        {"data": [
          {"id": "a", "title": "Happy Dance", "alt_text": "",
           "images": {"fixed_height": {"url": "https://media0.giphy.com/media/a/200.gif?cid=x&rid=200.gif", "width": "356", "height": "200"}}},
          {"id": "b", "title": "no rendition", "images": {"original": {"url": "https://media0.giphy.com/b.gif", "width": "1", "height": "1"}}},
          {"id": "c", "title": "Cheer", "alt_text": "A crowd cheering",
           "images": {"fixed_height": {"url": "https://media0.giphy.com/media/c/200.gif", "width": "200", "height": "200"}}}
        ], "meta": {"status": 200}}
        """
        let gifs = try Giphy.decode(Data(json.utf8))
        XCTAssertEqual(gifs.map(\.id), ["a", "c"])
        XCTAssertEqual(gifs[0].url.absoluteString, "https://media0.giphy.com/media/a/200.gif?cid=x&rid=200.gif")  // untouched
        XCTAssertEqual(gifs[0].width, 356); XCTAssertEqual(gifs[0].height, 200)
        XCTAssertEqual(gifs[0].alt, "Happy Dance")
        XCTAssertEqual(gifs[1].alt, "A crowd cheering")
    }

    func testAnEmptyReplyMeansNoGifs() throws {
        XCTAssertEqual(try Giphy.decode(Data(#"{"data": [], "meta": {"status": 200}}"#.utf8)), [])
    }
}
