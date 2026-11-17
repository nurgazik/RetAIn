import SafariServices
import SwiftUI

/// "See it in action" (D75): a word's film and TV clips on PlayPhrase.me, opened from the word card in Apple's
/// in-app browser. Their clips, hosted by them, nothing by us. Entertainment, not practice: it never moves the
/// schedule, the streak or "shown" (D74); opening clips is only logged as a "watch" event.
enum PlayPhrase {
    /// PlayPhrase's search for a word (the founder's link from a real search, 2026-11-16; `pos` left out).
    /// The search sits in the URL's fragment, so the word is encoded strictly: an "&" or "=" in it would
    /// otherwise end the query.
    static func searchURL(_ word: String) -> URL {
        let safe = CharacterSet.alphanumerics.union(.init(charactersIn: "-._~"))
        let q = word.trimmingCharacters(in: .whitespacesAndNewlines).addingPercentEncoding(withAllowedCharacters: safe) ?? ""
        return URL(string: "https://www.playphrase.me/#/search?q=\(q)&language=en")!
    }
}

/// Apple's in-app browser. Its Done button hands back to the caller, which closes the cover.
struct SafariView: UIViewControllerRepresentable {
    let url: URL
    let onDone: () -> Void

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let vc = SFSafariViewController(url: url)
        vc.delegate = context.coordinator
        vc.preferredControlTintColor = UIColor(Color.brandText)
        return vc
    }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(onDone: onDone) }

    final class Coordinator: NSObject, SFSafariViewControllerDelegate {
        let onDone: () -> Void
        init(onDone: @escaping () -> Void) { self.onDone = onDone }
        func safariViewControllerDidFinish(_ controller: SFSafariViewController) { onDone() }
    }
}
