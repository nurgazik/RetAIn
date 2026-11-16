import SafariServices
import SwiftUI

/// "See it in action" (D75; diagrams/flow-see-it-in-action.md): a reel of the user's learning words, one per
/// page, swipe up for the next. "Watch clips" opens PlayPhrase.me's search for the word in Apple's in-app
/// browser: their film and TV clips, hosted by them, nothing by us. Entertainment, not practice: it never moves
/// the schedule, the streak or "shown" (D74); opening clips is only logged as a "watch" event.
struct SeeItInActionView: View {
    /// Today's practice words, in practice order (D66); the rest of the learning words follow, A–Z.
    let practice: [PracticeItem]
    @State private var others: [ReelWord] = []
    @State private var current: Int?
    @State private var clips: ReelWord?

    struct ReelWord: Identifiable, Hashable {
        let id: Int
        let word: String
        let meaning: String
        let note: String?
    }

    /// The reel's words: today's learning practice words first, then every other learning word, A–Z.
    static func reel(_ practice: [PracticeItem], _ words: [Word]) -> [ReelWord] {
        let first = practice.filter { $0.status == "learning" }
            .map { ReelWord(id: $0.wordId, word: $0.word, meaning: $0.definition, note: $0.note) }
        let seen = Set(first.map(\.id))
        let rest = words.filter { $0.status == "learning" && !seen.contains($0.id) }
            .sorted { $0.word.localizedCaseInsensitiveCompare($1.word) == .orderedAscending }
            .map { ReelWord(id: $0.id, word: $0.word, meaning: $0.firstDefinition, note: $0.note) }
        return first + rest
    }

    /// PlayPhrase's search for a word (the founder's link from a real search, 2026-11-16; `pos` left out).
    /// The search sits in the URL's fragment, so the word is encoded strictly: an "&" or "=" in it would
    /// otherwise end the query.
    static func playPhraseURL(_ word: String) -> URL {
        let safe = CharacterSet.alphanumerics.union(.init(charactersIn: "-._~"))
        let q = word.trimmingCharacters(in: .whitespacesAndNewlines).addingPercentEncoding(withAllowedCharacters: safe) ?? ""
        return URL(string: "https://www.playphrase.me/#/search?q=\(q)&language=en")!
    }

    var body: some View {
        let words = Self.reel(practice, []) + others
        Group {
            if words.isEmpty {
                ContentUnavailableView("No words to watch", systemImage: "film",
                                       description: Text("Learning words show up here."))
            } else {
                ScrollView(.vertical) {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(words.enumerated()), id: \.element.id) { i, w in
                            page(w, i, words.count).containerRelativeFrame([.horizontal, .vertical])
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.paging)
                .scrollIndicators(.hidden)
                .scrollPosition(id: $current)
            }
        }
        .task {
            guard let all = try? await RetAInClient.shared.words() else { return }   // offline: today's words only
            let shown = Set(Self.reel(practice, []).map(\.id))
            others = Self.reel([], all).filter { !shown.contains($0.id) }
        }
        .fullScreenCover(item: $clips) { w in
            SafariView(url: Self.playPhraseURL(w.word)) { clips = nil }.ignoresSafeArea()
        }
    }

    private func page(_ w: ReelWord, _ i: Int, _ count: Int) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("SEE IT IN ACTION").font(.caption.bold()).foregroundStyle(.secondary)
                Spacer()
                Text("\(i + 1) of \(count)").font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Text(w.word).font(.system(size: 44, design: .serif)).fontDesign(.serif).bold()
                .foregroundStyle(Color.brandText).minimumScaleFactor(0.5).lineLimit(2)
                .accessibilityIdentifier("reel-word")
            Text(w.meaning).font(.body).foregroundStyle(Color.inkSoft)
            if let note = w.note, !note.isEmpty { YourNote(note: note) }
            Spacer(minLength: 0)
            Button {
                EventQueue.shared.lookedUp("watch", wordId: w.id, surface: "practice")
                clips = w
            } label: {
                Label("Watch clips", systemImage: "play.rectangle.fill")
            }
            .buttonStyle(ChunkyButtonStyle()).accessibilityIdentifier("watch-clips")
            Text("Film and TV clips from PlayPhrase.me").font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
            Label(i + 1 < count ? "Swipe up for the next word" : "That's all your learning words",
                  systemImage: i + 1 < count ? "chevron.up" : "checkmark")
                .font(.callout).foregroundStyle(.secondary).frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 24).padding(.vertical, 20)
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
