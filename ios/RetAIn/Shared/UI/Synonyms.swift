import SwiftUI

/// D92: a meaning's similar words as pills that wrap; each opens a popover with that word's meanings, rarity,
/// an example and "Add to my words". Lighter than the status chip (no ink outline), so they don't read as one.
struct SynonymRow: View {
    let words: [String]
    /// The card's word: what a word added from here is recorded as coming from.
    let from: String
    /// Saved words (lowercased), tinted with the highlighter; the card keeps it current after an add.
    let saved: Set<String>
    var onAdded: (String) -> Void = { _ in }

    var body: some View {
        FlowLayout(spacing: 6, lineSpacing: 6) {
            Text("similar").font(.subheadline.italic()).foregroundStyle(Color.inkSoft)
                .padding(.trailing, 2).accessibilityHidden(true)
            ForEach(words, id: \.self) { w in
                SynonymPill(word: w, from: from, saved: saved.contains(w.lowercased()), onAdded: onAdded)
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Similar words")
        .accessibilityIdentifier("synonyms")
    }
}

struct SynonymPill: View {
    let word: String
    let from: String
    let saved: Bool
    var onAdded: (String) -> Void
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            Text(word).font(.subheadline.weight(.medium)).foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)   // a long phrase wraps inside its pill, never "…"
                .padding(.horizontal, 11).padding(.vertical, 5)
                .background(saved ? Color.highlighter.opacity(0.45) : Color.card, in: Capsule())
                .overlay(Capsule().strokeBorder(saved ? Color.clear : Color.ruled, lineWidth: 1.5))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityValue(saved ? "In your words" : "")
        .accessibilityHint("Shows its meaning")
        .accessibilityIdentifier("synonym-\(word)")
        .popover(isPresented: $showing) {
            SynonymPopover(word: word, from: from, onAdded: onAdded)
                .presentationCompactAdaptation(.popover)
                .presentationBackground(Color.card)
        }
    }
}

/// What a tapped synonym shows (option A): meanings and rarity at once from the dictionary, then the example
/// once the model has written it (~2–5 s, kept on the shared card so the next tap is instant).
struct SynonymPopover: View {
    let word: String
    let from: String
    var onAdded: (String) -> Void
    static let meanings = 2   // the first meaning is sometimes an old one (churlish: "of a peasant")

    @State private var found: Lookup?
    @State private var missing = false
    @State private var failed: String?
    @State private var writing = false
    @State private var adding = false
    @State private var added = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let found { content(found) }
            else if missing {
                Text(word).font(.title3.weight(.bold)).foregroundStyle(Color.ink)
                Text("Not in the dictionary.").font(.subheadline).foregroundStyle(.secondary)
            } else if let failed {
                Text(failed).font(.footnote).foregroundStyle(.red)
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 120)
            }
        }
        .padding(16)
        .frame(width: 320, alignment: .leading)
        .accessibilityIdentifier("synonym-popover")
        .task { await load() }
    }

    @ViewBuilder private func content(_ l: Lookup) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Text(l.card.headword).font(.title3.weight(.bold)).foregroundStyle(Color.ink)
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
        let shown = Array(l.card.senses.prefix(Self.meanings))
        ForEach(Array(shown.enumerated()), id: \.offset) { i, s in
            VStack(alignment: .leading, spacing: 6) {
                if let pos = s.pos, i == 0 || shown[i - 1].pos != pos {   // the word type once, as on the card
                    Text(WordCardView.posName(pos)).font(.system(.subheadline, design: .serif)).fontDesign(.serif).italic()
                        .foregroundStyle(.tint)
                }
                Text(s.gloss).font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                if let e = s.examples.first {
                    Text(WordCardView.marked(e, l.card.headword)).font(.subheadline.italic()).foregroundStyle(Color.inkSoft)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(.opacity)
                }
            }
        }
        if writing {
            HStack(spacing: 8) { ProgressView().controlSize(.small); Text("Writing an example…") }
                .font(.footnote).foregroundStyle(.secondary)
        }
        if l.saved != nil || added {
            Label(added ? "Added to your words" : "In your words", systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.brandText)
                .padding(.top, 2).accessibilityIdentifier("synonym-saved")
        } else {
            Button { Task { await add(l.card.headword) } } label: {
                HStack { if adding { ProgressView() } else { Text("Add to my words") } }.frame(maxWidth: .infinity)
            }
            .buttonStyle(ChunkyButtonStyle(height: 44)).disabled(adding)
            .padding(.top, 2).accessibilityIdentifier("synonym-add")
        }
        Text("Wiktionary · examples by AI").font(.caption2).foregroundStyle(.secondary)
    }

    private func load() async {
        do { found = try await RetAInClient.shared.lookup(word) }
        catch APIError.http(404, _) { missing = true; return }
        catch { failed = "Couldn't look it up. \(error.localizedDescription)"; return }
        // option A: write the example now if the shared card has none yet
        guard let f = found, f.card.senses.prefix(Self.meanings).contains(where: { $0.examples.isEmpty }) else { return }
        writing = true; defer { writing = false }
        if let full = try? await RetAInClient.shared.lookupWithExamples(word) {
            withAnimation(Motion.quick(reduceMotion)) { found = full }
        }
    }

    private func add(_ headword: String) async {
        adding = true; defer { adding = false }
        do {
            _ = try await RetAInClient.shared.addWord(headword, via: from)
            withAnimation(Motion.quick(reduceMotion)) { added = true }
            onAdded(headword.lowercased())
            NotificationCenter.default.post(name: .wordsChanged, object: nil)
        } catch { failed = "Couldn't add it. \(error.localizedDescription)" }
    }
}

extension Notification.Name {
    /// A word was saved somewhere other than the Words screen (a synonym's popover): the list reloads.
    static let wordsChanged = Notification.Name("retain.wordsChanged")
}
