import ImageIO
import SwiftUI
import UIKit

/// GIFs on the word card (D80, test period only): GIPHY's top 3 for the word, a funny picture to remember it by.
/// GIPHY's rules (developers.giphy.com, read 2026-11-30): the search is called from the phone, never through our
/// server; nothing is stored, reordered or filtered; media URLs are used untouched; "Powered By GIPHY" is shown.
/// The key is the iOS API key, from Config/Secrets.xcconfig (gitignored) via Info.plist; no key → no GIFs.
enum Giphy {
    struct Gif: Decodable, Equatable, Identifiable {
        let id: String
        let url: URL
        let width: Double, height: Double
        let alt: String
    }

    static var apiKey: String {
        ((Bundle.main.object(forInfoDictionaryKey: "GIPHY_API_KEY") as? String) ?? "").trimmingCharacters(in: .whitespaces)
    }

    /// GIPHY's search: the word as is, top 3, rating G (the family-friendly level), English. nil without a key.
    static func searchURL(_ word: String, key: String = apiKey) -> URL? {
        guard !key.isEmpty else { return nil }
        var c = URLComponents(string: "https://api.giphy.com/v1/gifs/search")!
        c.queryItems = [.init(name: "api_key", value: key),
                        .init(name: "q", value: word.trimmingCharacters(in: .whitespacesAndNewlines)),
                        .init(name: "limit", value: "3"), .init(name: "rating", value: "g"), .init(name: "lang", value: "en")]
        return c.url
    }

    /// The reply's GIFs in GIPHY's order: the 200-pixel-tall rendition ("fixed_height"; sizes come as strings).
    static func decode(_ data: Data) throws -> [Gif] {
        struct Reply: Decodable { let data: [Item] }
        struct Item: Decodable {
            let id: String; let title: String?; let alt_text: String?
            let images: [String: Rendition]
        }
        struct Rendition: Decodable { let url: String?; let width: String?; let height: String? }
        return try JSONDecoder().decode(Reply.self, from: data).data.compactMap { item in
            guard let r = item.images["fixed_height"], let s = r.url, let url = URL(string: s),
                  let w = Double(r.width ?? ""), let h = Double(r.height ?? ""), h > 0 else { return nil }
            let alt = [item.alt_text, item.title].compactMap { $0 }.first { !$0.isEmpty } ?? "GIF"
            return Gif(id: item.id, url: url, width: w, height: h, alt: alt)
        }
    }

    /// No disk or memory cache: GIPHY forbids keeping their results or media.
    static let session = URLSession(configuration: .ephemeral)

    static func search(_ word: String) async -> [Gif] {
        guard let url = searchURL(word) else { return [] }
        guard let (data, resp) = try? await session.data(from: url),
              (resp as? HTTPURLResponse)?.statusCode == 200 else { return [] }
        return (try? decode(data)) ?? []
    }
}

/// The card's GIF row: hidden until GIPHY answers, and hidden for good when it returns nothing or fails.
struct GifRow: View {
    let word: String
    @State private var gifs: [Giphy.Gif] = []
    static let height: CGFloat = 120

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {   // always present, so the search runs (an empty Group has no view to run it on)
            if !gifs.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(gifs) { g in
                                AnimatedGIF(url: g.url)
                                    .frame(width: Self.height * g.width / g.height, height: Self.height)
                                    .background(Color.secondary.opacity(0.12))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                    .accessibilityLabel(g.alt)
                            }
                        }
                    }
                    Text("Powered By GIPHY").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("word-gifs")
            }
        }
        .task(id: word) { gifs = await Giphy.search(word) }
    }
}

/// One GIF, played by Apple's ImageIO animator: frames are decoded one at a time (small memory, which matters in
/// the share extension), and the animation stops when the view goes away.
struct AnimatedGIF: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> UIImageView {
        let v = UIImageView()
        v.contentMode = .scaleAspectFill
        v.clipsToBounds = true
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        v.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        context.coordinator.load(url, into: v)
        return v
    }
    func updateUIView(_ v: UIImageView, context: Context) {}
    static func dismantleUIView(_ v: UIImageView, coordinator: Coordinator) { coordinator.stop() }
    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        private var stopped = false
        private var task: Task<Void, Never>?

        func load(_ url: URL, into view: UIImageView) {
            task = Task { @MainActor [weak self, weak view] in
                guard let (data, _) = try? await Giphy.session.data(from: url), let self, !self.stopped else { return }
                CGAnimateImageDataWithBlock(data as CFData, nil) { [weak self, weak view] _, image, stop in
                    guard let self, let view, !self.stopped else { stop.pointee = true; return }
                    view.image = UIImage(cgImage: image)
                }
            }
        }
        func stop() { stopped = true; task?.cancel() }
    }
}
