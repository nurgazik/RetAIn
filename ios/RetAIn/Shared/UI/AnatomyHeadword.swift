import SwiftUI

/// The word card's headword split into its parts (D103, Figma retain-034 option A, "seams"): the word stays joined,
/// a coloured bar under each part, its gloss under the bar; the card puts literal(_:) on the line below. A part with no gloss (an everyday
/// word, or an ending that only marks the word type) shows its form with a hyphen instead (-ity, in-).
/// A long word steps down a type size rather than wrapping mid-part.
struct AnatomyHeadword: View {
    let anatomy: Anatomy

    var body: some View {
        ViewThatFits(in: .horizontal) {
            ForEach(Self.sizes, id: \.self) { parts(Font.system($0, design: .serif).bold()) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(anatomy))
        .accessibilityIdentifier("word-anatomy")
    }

    /// The line under the header row: the parts read together.
    static func literal(_ a: Anatomy) -> some View {
        Text("literally “\(a.literal)”")
            .font(.system(.body, design: .serif).italic()).foregroundStyle(Color.brandText)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("word-anatomy-literal")
    }

    static let sizes: [Font.TextStyle] = [.largeTitle, .title, .title2]

    private func parts(_ font: Font) -> some View {
        SeamsLayout {
            ForEach(Array(anatomy.parts.enumerated()), id: \.offset) { i, p in
                VStack(spacing: 6) {
                    Text(p.text).font(font).foregroundStyle(Color.ink)
                    Capsule().fill(Color.seams[i % Color.seams.count]).frame(height: 4).padding(.horizontal, 1)
                }
            }
            ForEach(Array(anatomy.parts.enumerated()), id: \.offset) { i, p in
                Text(Self.label(p, at: i, of: anatomy.parts.count))
                    .font(.system(.footnote, design: .serif).italic())
                    .foregroundStyle(p.gloss == nil ? Color.inkFaint : Color.inkSoft)
                    .lineLimit(1).fixedSize()
            }
        }
    }

    /// The gloss, or the part's form with a hyphen where it joins the rest (in-, -ity, -ul-).
    static func label(_ p: Anatomy.Part, at i: Int, of n: Int) -> String {
        if let g = p.gloss { return g }
        switch p.kind {
        case "prefix": return p.text + "-"
        case "suffix": return "-" + p.text
        default: return i == 0 ? p.text : (i == n - 1 ? "-" + p.text : "-\(p.text)-")
        }
    }

    static func spoken(_ a: Anatomy) -> String {
        let parts = a.parts.map { p in p.gloss.map { "\(p.text), \($0)" } ?? p.text }.joined(separator: "; ")
        return "\(a.parts.map(\.text).joined()), made of: \(parts)"
    }
}

/// First half of the subviews: the parts (letters over their bar), side by side with no gap, so the word reads
/// whole. Second half: one gloss per part, centred under it, nudged sideways so no two touch, kept inside the
/// width it's offered.
private struct SeamsLayout: Layout {
    static let gap: CGFloat = 8, below: CGFloat = 4

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let (parts, glosses) = split(subviews)
        let ps = parts.map { $0.sizeThatFits(.unspecified) }
        let gs = glosses.map { $0.sizeThatFits(.unspecified) }
        let word = ps.reduce(0) { $0 + $1.width }
        let need = max(word, gs.reduce(0) { $0 + $1.width } + Self.gap * CGFloat(max(0, gs.count - 1)))
        return CGSize(width: need, height: (ps.map(\.height).max() ?? 0) + Self.below + (gs.map(\.height).max() ?? 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let (parts, glosses) = split(subviews)
        let ps = parts.map { $0.sizeThatFits(.unspecified) }
        let gs = glosses.map { $0.sizeThatFits(.unspecified) }
        var x = bounds.minX, centres: [CGFloat] = []
        for (v, s) in zip(parts, ps) {
            v.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(s))
            centres.append(x + s.width / 2); x += s.width
        }
        // centred under the part, then pushed right past the previous gloss, then pulled back inside the right edge
        var xs = zip(centres, gs).map { $0 - $1.width / 2 }
        for i in xs.indices {
            xs[i] = max(xs[i], i == 0 ? bounds.minX : xs[i - 1] + gs[i - 1].width + Self.gap)
        }
        for i in xs.indices.reversed() {
            let limit = i == xs.count - 1 ? bounds.maxX : xs[i + 1] - Self.gap
            xs[i] = max(bounds.minX, min(xs[i], limit - gs[i].width))
        }
        let y = bounds.minY + (ps.map(\.height).max() ?? 0) + Self.below
        for (i, v) in glosses.enumerated() { v.place(at: CGPoint(x: xs[i], y: y), proposal: ProposedViewSize(gs[i])) }
    }

    private func split(_ s: Subviews) -> (Subviews.SubSequence, Subviews.SubSequence) {
        (s.prefix(s.count / 2), s.suffix(s.count / 2))
    }
}
