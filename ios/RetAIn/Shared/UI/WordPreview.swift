import SwiftUI

/// A word looked up before it's retained (D92 synonyms, D94 the Words tab): meanings and rarity at once from the
/// dictionary, then an example once the model has written it (option A: ~2–5 s on the first look, then kept on
/// the shared card), and "Retain it". A popover on a word card; a full screen from the Words tab's search.
struct WordPreview: View {
    enum Style { case popover, screen }
    let word: String
    /// The card's word when this is one of its synonyms (recorded as where it came from).
    var via: String? = nil
    var style: Style = .screen
    var onRetained: (String) -> Void = { _ in }

    @State private var found: Lookup?
    @State private var missing = false
    @State private var failed: String?
    @State private var writing = false
    @State private var adding = false
    @State private var added = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// A popover shows 2 meanings (a word's first is sometimes an old one: churlish, "of a peasant"); the
    /// screen shows as many as the card does before "Show all" (D81).
    private var meanings: Int { style == .popover ? 2 : WordCardView.firstMeanings }

    var body: some View {
        switch style {
        case .popover:
            stack.padding(16).frame(width: 320, alignment: .leading).accessibilityIdentifier("synonym-popover")
        case .screen:
            ScrollView { stack.padding().frame(maxWidth: .infinity, alignment: .leading) }
                .background(Color.paper)
                .navigationBarTitleDisplayMode(.inline)
                .accessibilityIdentifier("word-preview")
        }
    }

    private var stack: some View {
        VStack(alignment: .leading, spacing: style == .popover ? 12 : 16) {
            if let found { content(found) }
            else if missing { unknown }
            else if failed == nil { ProgressView().frame(maxWidth: .infinity, minHeight: 120) }
            if let failed { Text(failed).font(.footnote).foregroundStyle(.red) }   // the look-up's or the retain's
        }
        .task(id: word) { await load() }
    }

    private var title: Font {   // D100: words in New York
        style == .popover ? .system(.title3, design: .serif).bold() : .system(.largeTitle, design: .serif).bold()
    }

    @ViewBuilder private func content(_ l: Lookup) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 10) {
                Text(l.card.headword).font(title).foregroundStyle(Color.ink)
                Spacer(minLength: 8)
                if let r = l.card.rarity {
                    HStack(spacing: 6) {
                        RarityIcon(band: r.band, scale: 0.6)
                        Text(r.label.lowercased()).font(.system(.subheadline, design: .serif)).fontDesign(.serif).italic()
                            .foregroundStyle(Color.inkSoft)
                    }
                    .accessibilityElement(children: .ignore).accessibilityLabel("\(r.label): you'd meet it \(r.often)")
                }
            }
            if l.card.headword != word.lowercased() {   // bolstered → bolster, as saving does
                Text("from “\(word.lowercased())”").font(.subheadline).foregroundStyle(.secondary)
            }
        }
        let shown = Array(l.card.senses.prefix(meanings))
        ForEach(Array(shown.enumerated()), id: \.offset) { i, s in
            VStack(alignment: .leading, spacing: 6) {
                if let pos = s.pos, i == 0 || shown[i - 1].pos != pos {   // the word type once, as on the card
                    Text(WordCardView.posName(pos)).font(.system(.subheadline, design: .serif)).fontDesign(.serif).italic()
                        .foregroundStyle(Color.inkSoft)
                }
                Text(s.gloss).font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                if let e = s.examples.first {   // as on the word card (D100): New York beside a highlighter bar
                    Text(WordCardView.marked(e, l.card.headword)).font(.system(.subheadline, design: .serif)).foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.leading, 12)
                        .overlay(alignment: .leading) { Capsule().fill(Color.highlighter).frame(width: 3).accessibilityHidden(true) }
                        .transition(.opacity)
                }
            }
        }
        if l.card.senses.count > meanings {
            Text("\(l.card.senses.count - meanings) more meaning\(l.card.senses.count - meanings == 1 ? "" : "s") on its card once retained")
                .font(.footnote).foregroundStyle(.secondary)
        }
        if writing {
            HStack(spacing: 8) { ProgressView().controlSize(.small); Text("Writing an example…") }
                .font(.footnote).foregroundStyle(.secondary)
        }
        if l.saved != nil || added { retainedLabel(added) } else { retainButton(l.card.headword, "Retain it") }
        Text("Wiktionary · examples by AI").font(.caption2).foregroundStyle(.secondary)
    }

    /// Not in the dictionary: a synonym stops here; a word typed in the Words tab can still be retained, and the
    /// capture flow asks the model (a real word gets an AI-written card; anything else is saved as unverified).
    @ViewBuilder private var unknown: some View {
        Text(word.lowercased()).font(title).foregroundStyle(Color.ink)
        Text("Not in the dictionary.").font(.subheadline).foregroundStyle(.secondary)
        if style == .screen {
            if added { retainedLabel(true) } else {
                retainButton(word.lowercased(), "Retain it anyway")
                Text("AI writes its card. Check the spelling first.").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func retainedLabel(_ now: Bool) -> some View {
        Label(now ? "Retaining it" : "Already retaining", systemImage: "checkmark.circle.fill")
            .font(.subheadline.weight(.semibold)).foregroundStyle(Color.brandText)
            .padding(.top, 2).accessibilityIdentifier("synonym-saved")
    }

    private func retainButton(_ headword: String, _ label: String) -> some View {
        Button { Task { await retain(headword) } } label: {
            HStack { if adding { ProgressView() } else { Text(label) } }.frame(maxWidth: .infinity)
        }
        .buttonStyle(FlatButtonStyle(height: 44)).disabled(adding)
        .padding(.top, 2).accessibilityIdentifier("synonym-add")
    }

    private func load() async {
        if style == .screen { EventQueue.shared.previewed(word.lowercased()) }   // D94: looked up, maybe not retained
        do { found = try await RetAInClient.shared.lookup(word) }
        catch APIError.http(404, _) { missing = true; return }
        catch { failed = "Couldn't look it up. \(error.localizedDescription)"; return }
        // option A: write the examples now if the shared card has none yet
        guard let f = found, f.card.senses.prefix(meanings).contains(where: { $0.examples.isEmpty }) else { return }
        writing = true; defer { writing = false }
        if let full = try? await RetAInClient.shared.lookupWithExamples(word) {
            withAnimation(Motion.quick(reduceMotion)) { found = full }
        }
    }

    private func retain(_ headword: String) async {
        adding = true; defer { adding = false }
        do {
            _ = try await RetAInClient.shared.addWord(headword, via: via)
            withAnimation(Motion.quick(reduceMotion)) { added = true }
            onRetained(headword.lowercased())
            NotificationCenter.default.post(name: .wordsChanged, object: nil)
        } catch { failed = "Couldn't retain it. \(error.localizedDescription)" }
    }
}
