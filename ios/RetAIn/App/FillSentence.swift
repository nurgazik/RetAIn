import SwiftUI

/// The fill-in sentence with a live gap (D65): one misty, stardusted tile per letter of the answer; typed
/// letters condense out of the dust, with no judgment while typing. A wrong try shows the wrong word bold over a light
/// red highlighter (tap: try again; its meaning is in the verdict under the card, 2026-12-18); a right one shows the word bold with a highlighter stroke
/// swept in behind it (tap: its card). D88 replaced D65's shake: errors are quiet and corrective. Words and gap wrap
/// together (FlowLayout), so the gap is a real view with a real width and can't hang off a line end.
struct FillSentence: View {
    /// blank: dust only, nothing to type here (hangman's hint sentence and note, 2026-12-15).
    enum Gap: Equatable { case typing(String), wrong(String), solved(String), blank }
    let text: String            // the sentence with "_____" where the word goes
    let letters: Int
    let gap: Gap
    var misses = 0              // wrong tries so far: each new one draws the strike again and plays the error haptic
    var active = false          // the keyboard is up: a caret blinks in the next cell
    var onTapWrong: () -> Void = {}
    var onTapSolved: () -> Void = {}
    var font: Font = .system(.title3, design: .serif)

    @ScaledMetric(relativeTo: .title3) private var space: CGFloat = 5

    var body: some View {
        FlowLayout(spacing: space, lineSpacing: 6) {
            ForEach(Array(text.split(separator: " ").enumerated()), id: \.offset) { _, token in
                if let blank = token.range(of: "_____") {  // punctuation stays glued to the gap: "_____,"
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text(token[..<blank.lowerBound])
                        LetterGap(letters: letters, gap: gap, misses: misses, active: active,
                                  onTapWrong: onTapWrong, onTapSolved: onTapSolved)
                        Text(token[blank.upperBound...])
                    }
                } else {
                    Text(token)
                }
            }
        }
        .font(font).fontDesign(.serif)
    }
}

/// The gap itself: letter cells over stardust while typing, or the wrong / solved word.
private struct LetterGap: View {
    let letters: Int
    let gap: FillSentence.Gap
    let misses: Int
    let active: Bool
    let onTapWrong: () -> Void
    let onTapSolved: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .title3) private var cell: CGFloat = 16
    private let gutter: CGFloat = 2

    var body: some View {
        content
            .padding(.horizontal, 2)
            .sensoryFeedback(.notThisTime, trigger: misses)
            .sensoryFeedback(.gotIt, trigger: solved) { _, now in now }
    }

    private var solved: Bool { if case .solved = gap { true } else { false } }

    @ViewBuilder private var content: some View {
        switch gap {
        case .solved(let word):
            Text(word).bold().foregroundStyle(Color.brandText)   // tap: the word's card
                .highlighterSweep()
                .onTapGesture(perform: onTapSolved)
                .accessibilityIdentifier("solved-word")
                .accessibilityAddTraits(.isButton)
                .transition(.opacity)
        case .wrong(let word):   // founder's pick "B" (retain-033): bold over a light red highlighter, no strike
            Text(word).bold().foregroundStyle(Color.ink)
                .highlighterSweep(colour: Color.red.opacity(0.3))
                .id(misses)   // each wrong try sweeps again
                .onTapGesture(perform: onTapWrong)
                .accessibilityAddTraits(.isButton)
        case .blank:
            cells(typed: "", next: nil).accessibilityElement().accessibilityLabel("blank")
        case .typing(let typed):
            cells(typed: typed, next: typed.count < letters ? typed.count : nil)
        }
    }

    @ViewBuilder private func cells(typed: String, next: Int?) -> some View {
        let chars = Array(typed)
        HStack(alignment: .firstTextBaseline, spacing: gutter) {
            ForEach(0..<max(letters, chars.count), id: \.self) { i in
                ZStack {
                    Text("Mg").fixedSize().hidden()  // a line's height and baseline, so cells sit on the text
                    if i < chars.count {
                        Text(String(chars[i])).fixedSize()
                            .transition(.asymmetric(insertion: .scale(scale: 0.2).combined(with: .opacity),
                                                    removal: .opacity))
                    }
                }
                .frame(width: cell)
            }
        }
        .background {
            Stardust(empty: (0..<letters).map { $0 >= chars.count }, next: next,
                     cell: cell, gutter: gutter, caret: active, still: reduceMotion)
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: typed)
    }
}

/// A misty tile per letter, text-high, so the gap reads as "type here"; empty tiles shimmer with dust,
/// the next one glows brighter and carries a blinking caret while the keyboard is up. Shared by the
/// fill-in gap (D65) and hangman (D69, where wrong guesses thicken the mist). One Canvas;
/// particle positions are fixed per cell (seeded), only brightness and a slight drift move.
struct Stardust: View {
    let empty: [Bool]           // per cell: true = still dust (no letter there yet)
    var tiles: [Bool]? = nil    // per cell: draw its tile (nil = every cell); hangman's spaces have none
    var next: Int? = nil        // the cell that glows brighter (and carries the caret)
    let cell: CGFloat
    let gutter: CGFloat
    var caret = false
    var mist = 0.0              // 0…1: denser, darker dust (hangman's wrong guesses, D69)
    let still: Bool             // Reduce Motion: a still frame, a steady caret

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: still)) { timeline in
            let t = still ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { g, size in
                let ink = GraphicsContext.Shading.color(.brandText)
                for i in empty.indices where tiles?[i] ?? true {  // a tile under every letter, shown or not
                    var tile = g
                    tile.opacity = (i == next ? 0.2 : 0.1) + 0.2 * mist
                    tile.fill(Path(roundedRect: CGRect(x: CGFloat(i) * (cell + gutter), y: size.height * 0.06,
                                                       width: cell, height: size.height * 0.88), cornerRadius: 4), with: ink)
                }
                if caret, let next, still || Int(t * 2) % 2 == 0 {
                    let x = CGFloat(next) * (cell + gutter) + 2
                    g.fill(Path(CGRect(x: x, y: size.height * 0.18, width: 1.5, height: size.height * 0.64)), with: ink)
                }
                for i in empty.indices where empty[i] {
                    let left = CGFloat(i) * (cell + gutter)
                    let glow = i == next
                    for k in 0..<((glow ? 12 : 9) + Int(mist * 10)) {
                        let r = { (n: Int) in Self.noise(i, k * 7 + n) }
                        let x = left + cell * (0.12 + 0.76 * r(1)) + sin(t * 0.7 + 6.3 * r(2)) * 1.2
                        let y = size.height * (0.28 + 0.58 * r(3)) + cos(t * 0.6 + 6.3 * r(4)) * 1.2
                        let radius = 0.6 + 1.0 * r(5)
                        var dot = g
                        dot.opacity = min(1, (0.2 + 0.65 * (0.5 + 0.5 * sin(t * (1.4 + 2.2 * r(6)) + 6.3 * r(7)))) * (glow ? 1.3 : 1) * (1 + 0.4 * mist))
                        dot.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)),
                                 with: ink)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// A fixed pseudo-random number in 0..<1 for (cell, n): same dust every frame and every launch.
    private static func noise(_ i: Int, _ n: Int) -> Double {
        let x = sin(Double(i * 127 + n * 311) * 12.9898) * 43758.5453
        return x - x.rounded(.down)
    }
}
