import SwiftUI

/// D92: a meaning's similar words as pills that wrap; each opens a popover with that word's meanings, rarity,
/// an example and "Retain it" (D93). Lighter than the status chip (no ink outline), so they don't read as one.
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
            Text(word).font(.system(.subheadline, design: .serif)).foregroundStyle(Color.ink)   // D100: words in New York
                .fixedSize(horizontal: false, vertical: true)   // a long phrase wraps inside its pill, never "…"
                .padding(.horizontal, 11).padding(.vertical, 5)
                .background(saved ? Color.highlighter.opacity(0.45) : Color.card, in: Capsule())
                .overlay(Capsule().strokeBorder(saved ? Color.clear : Color.hairline, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityValue(saved ? "Already retaining" : "")
        .accessibilityHint("Shows its meaning")
        .accessibilityIdentifier("synonym-\(word)")
        .popover(isPresented: $showing) {
            WordPreview(word: word, via: from, style: .popover, onRetained: onAdded)
                .presentationCompactAdaptation(.popover)
                .presentationBackground(Color.card)
        }
    }
}

extension Notification.Name {
    /// A word was saved somewhere other than the Words screen (a synonym's popover): the list reloads.
    static let wordsChanged = Notification.Name("retain.wordsChanged")
}
