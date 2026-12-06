import SwiftUI

/// How much reading sits between two meetings with a word (D90 bands): one book, a stack, a shelf,
/// a bookcase. A distance, not a score: nothing fills up. Same geometry as Figma's "Light/Rarity icon"
/// (a 32×26 grid), drawn in code so it scales and follows dark mode.
struct RarityIcon: View {
    let band: String
    var scale: CGFloat = 1

    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / 32, y: size.height / 26)
            Self.draw(band, in: &ctx)
        }
        .frame(width: 32 * scale, height: 26 * scale)   // callers give it a spoken label
    }

    private static func draw(_ band: String, in ctx: inout GraphicsContext) {
        /// A book's outline: card face, ink line drawn inside the edge (as Figma's inside stroke).
        func book(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, r: CGFloat = 1, line: CGFloat = 1.5) {
            let p = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h).insetBy(dx: line / 2, dy: line / 2), cornerRadius: max(r - line / 2, 0))
            ctx.fill(p, with: .color(.card))
            ctx.stroke(p, with: .color(.ink), lineWidth: line)
        }
        func bar(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, r: CGFloat = 0, color: Color = .ink) {
            ctx.fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), with: .color(color))
        }
        switch band {
        case "common":                       // one book: you'll meet it in this one
            book(12, 3, 8, 22, r: 1.5); bar(14, 7, 4, 1.5)
        case "occasional":                   // a short stack
            book(4, 19, 24, 6); book(7, 13, 21, 6); book(3, 7, 23, 6)
        case "uncommon":                     // a shelf
            for (i, h) in [15, 19, 13, 18, 14, 17].enumerated() { book(1 + CGFloat(i) * 5, 23 - CGFloat(h), 4, CGFloat(h), line: 1.25) }
            bar(0, 23, 32, 2, r: 1)
        default:                             // a bookcase
            for (base, heights) in [(12.5, [8, 9, 7, 9, 8, 6, 9]), (24.5, [9, 7, 9, 8, 9, 7, 8])] {
                for (i, h) in heights.enumerated() { bar(4 + CGFloat(i) * 3.5, base - CGFloat(h), 2.5, CGFloat(h), r: 0.5, color: .inkSoft) }
            }
            let frame = Path(roundedRect: CGRect(x: 1, y: 0, width: 30, height: 26).insetBy(dx: 0.75, dy: 0.75), cornerRadius: 1.25)
            ctx.stroke(frame, with: .color(.ink), lineWidth: 1.5)
            bar(1, 12.5, 30, 1.5)
        }
    }
}

/// The word card's rarity: the icon alone, with a 44 pt tap area; a tap opens the legend in a popover
/// (not a sheet: the card is already a sheet in Practice and the reader).
struct RarityButton: View {
    let rarity: Rarity
    @State private var showing = false

    var body: some View {
        Button { showing = true } label: {
            RarityIcon(band: rarity.band, scale: 0.75).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(rarity.label): you'd meet it \(rarity.often)")
        .accessibilityHint("Shows how often you'd meet words in each band")
        .accessibilityIdentifier("rarity")
        .popover(isPresented: $showing) {
            RarityLegend(current: rarity.band)
                .presentationCompactAdaptation(.popover)
                .presentationBackground(Color.card)
        }
    }
}

/// All four bands, this word's marked with highlighter ("you are here", not a score).
struct RarityLegend: View {
    let current: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let big = typeSize.isAccessibilitySize   // icon above the text, so words never break mid-word
        VStack(alignment: .leading, spacing: 6) {
            Text("How often you'd meet it").font(.headline).foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("Reading between two meetings with a word").font(.subheadline).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: 2) {
                ForEach(Rarity.bands, id: \.self) { band in
                    let here = band == current
                    let layout = big ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6)) : AnyLayout(HStackLayout(spacing: 12))
                    layout {
                        RarityIcon(band: band)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(Rarity.label(band).lowercased()).font(.system(.body, design: .serif)).fontDesign(.serif).italic()   // the app's rounded default overrides design: alone
                                .foregroundStyle(Color.ink)
                            Text(Rarity.often(band)).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 7).padding(.horizontal, 8)
                    .background(here ? Color.highlighter.opacity(0.4) : .clear, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(alignment: .topTrailing) {   // floats, so it never squeezes the "how often" line
                        if here && !big { Text("this word").font(.caption.weight(.bold)).foregroundStyle(Color.onHighlighter).padding(8) }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(here ? .isSelected : [])
                }
            }
            .padding(.top, 6)
            Text("How common: wordfreq").font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(width: big ? 340 : 320, alignment: .leading)   // 320 keeps "about once every 10–100 books" on one line
        .accessibilityIdentifier("rarity-legend")
    }
}

#Preview {
    VStack(spacing: 24) {
        HStack { ForEach(Rarity.bands, id: \.self) { RarityIcon(band: $0) } }
        RarityLegend(current: "uncommon").background(Color.card)
    }
    .padding().background(Color.paper)
}
