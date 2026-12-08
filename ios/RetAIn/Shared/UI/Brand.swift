import SwiftUI
import UIKit

// The notebook look (D70): cream paper, ink outlines, chunky cards and buttons that press down onto a
// solid edge; ink blue for main actions, highlighter yellow as the accent; ruled lines only on note cards.
// Every colour has a light and a dark value. Native chrome (tab bar, navigation bar, sheets) stays Apple's.

extension Color {
    private static func pair(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
    }
    static let paper = pair(0xF7F0DC, 0x1B1915)        // the screen behind everything
    static let card = pair(0xFFFCF2, 0x29261F)         // cards and the light buttons' face
    static let ink = pair(0x2B3A55, 0xD8D0BA)          // outlines and the 3D edge
    static let inkSoft = pair(0x5B6472, 0xA9A290)      // secondary text on paper
    static let brand = pair(0x2B4C7E, 0x3E64A2)        // ink blue: main buttons, fills (white text on it)
    static let brandEdge = pair(0x1B3257, 0x223A61)    // the main buttons' edge
    static let brandText = pair(0x2B4C7E, 0x9DBCF0)    // ink blue as text or line work on paper
    static let highlighter = pair(0xF5CF4A, 0xD9B43A)  // the accent: progress, highlights, tape
    static let onHighlighter = pair(0x1E2A3B, 0x1B1915) // text on highlighter: dark in both modes
    static let margin = pair(0xE3A19B, 0x8C4A45)       // a note card's red margin line
    static let ruled = pair(0xC9D8E6, 0x3A4555)        // a note card's ruled lines
    static let done = pair(0x2A7F45, 0x2F8A4C)         // a button that just did its job (white text on it)
    static let doneEdge = pair(0x1B5A30, 0x1F6335)     // its edge
}

extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat(rgb >> 16 & 0xFF) / 255, green: CGFloat(rgb >> 8 & 0xFF) / 255,
                  blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
    }
}

extension UIFont {
    /// Handwriting (Caveat, SIL OFL 1.1, App/Fonts; bundled in the app and both extensions), found by its
    /// family (the variable font's PostScript names don't match "Caveat"), bold, scaled with Dynamic Type.
    static func hand(_ size: CGFloat, relativeTo style: UIFont.TextStyle = .title1) -> UIFont {
        let family = UIFontDescriptor(fontAttributes: [.family: "Caveat"])
        let font = UIFont(descriptor: family.withSymbolicTraits(.traitBold) ?? family, size: size)
        return UIFontMetrics(forTextStyle: style).scaledFont(for: font)
    }
}

extension Font {
    /// Handwriting, for screen titles and the user's notes only: it tires the eye in long text.
    static func hand(_ size: CGFloat, relativeTo style: UIFont.TextStyle = .title1) -> Font {
        Font(UIFont.hand(size, relativeTo: style))
    }
}

// MARK: motion and feedback (D88; docs/micro-interactions-research.md §6)
// The more often a moment happens, the less motion it gets. Three springs, used everywhere; under Reduce Motion
// every one becomes a short fade (callers pass `reduce`). Each haptic means one thing across the app.

enum Motion {
    /// Small confirmations: a letter landing, a mark appearing, a hint unfolding.
    static let quick = Animation.snappy(duration: 0.2)
    /// Anything that travels: the progress bar, card to card, numbers rolling.
    static let move = Animation.smooth(duration: 0.35)
    /// Once-a-day moments only; the one place with bounce.
    static let celebrate = Animation.spring(duration: 0.5, bounce: 0.2)
    /// What every token becomes under Reduce Motion.
    static let fade = Animation.easeOut(duration: 0.2)

    static func quick(_ reduce: Bool) -> Animation { reduce ? fade : quick }
    static func move(_ reduce: Bool) -> Animation { reduce ? fade : move }
}

extension SensoryFeedback {
    /// You got it: a right answer, a won game, the session done, a word added.
    static let gotIt = SensoryFeedback.success
    /// Nearly: "could be better", "close".
    static let nearly = SensoryFeedback.warning
    /// Not this time: a wrong answer or a wrong try.
    static let notThisTime = SensoryFeedback.error
    /// A value changed: a right hangman letter.
    static let ticked = SensoryFeedback.selection
    // Nothing on typing, the next card, hints, XP or opening the app.
}

extension View {
    /// A right answer (D88): a highlighter stroke sweeps in behind the content, left to right (Reduce Motion: fades in).
    func highlighterSweep(_ on: Bool = true) -> some View { modifier(HighlighterSweep(on: on)) }
    /// A wrong try (D88): a red-pencil line draws across the content, left to right (Reduce Motion: fades in).
    func pencilStrike() -> some View { modifier(PencilStrike()) }
}

private struct HighlighterSweep: ViewModifier {
    let on: Bool
    @State private var drawn = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    func body(content: Content) -> some View {
        content
            .background(alignment: .leading) {
                GeometryReader { g in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Color.highlighter.opacity(0.85))
                        .frame(width: (drawn || reduce) ? g.size.width + 8 : 0, height: g.size.height * 0.62)
                        .opacity(reduce && !drawn ? 0 : 1)
                        .offset(x: -4, y: g.size.height * 0.3)
                }
                .accessibilityHidden(true)
            }
            .onAppear { if on { draw() } }
            .onChange(of: on) { _, now in if now { draw() } else { drawn = false } }
    }

    private func draw() {
        withAnimation(reduce ? Motion.fade : .easeOut(duration: 0.18)) { drawn = true }
    }
}

private struct PencilStrike: ViewModifier {
    @State private var drawn = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(Color.red.opacity(0.85))
                        .frame(width: (drawn || reduce) ? g.size.width + 4 : 0, height: 2)
                        .opacity(reduce && !drawn ? 0 : 1)
                        .rotationEffect(.degrees(-3))
                        .offset(x: -2, y: g.size.height * 0.52)
                }
                .accessibilityHidden(true)
            }
            .onAppear { withAnimation(reduce ? Motion.fade : .easeOut(duration: 0.15)) { drawn = true } }
    }
}

/// A chunky button: the face sits on a solid edge 4 pt below it and presses down onto it.
struct ChunkyButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, destructive, done }   // done: green for a moment after it worked
    var kind: Kind = .primary
    var height: CGFloat = 54
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let face: Color = kind == .primary ? .brand : kind == .done ? .done : .card
        let edge: Color = kind == .primary ? .brandEdge : kind == .done ? .doneEdge : .ink
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return configuration.label
            .font(.system(.headline, design: .rounded).weight(.heavy))
            .foregroundStyle(kind == .primary || kind == .done ? Color.white : kind == .destructive ? Color.red : Color.ink)
            .padding(.horizontal, 16)   // room for a button sized to its label
            .frame(maxWidth: .infinity, minHeight: height)
            .background(face, in: shape)
            .overlay(shape.strokeBorder(edge, lineWidth: 2))
            .offset(y: pressed ? 4 : 0)
            .background(shape.fill(edge).offset(y: 4))
            .padding(.bottom, 4)
            .opacity(enabled ? 1 : 0.45)
            .animation(.spring(response: 0.18, dampingFraction: 0.6), value: pressed)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: pressed) { _, now in now }   // snapped into place (D88)
    }
}

extension View {
    /// A native list or form on paper: cream rows (give each row `.listRowBackground(Color.card)`), the
    /// system's swipe actions, search and pull-to-refresh untouched.
    func notebookList() -> some View {
        scrollContentBackground(.hidden).background(Color.paper)
    }

    /// A small ink-outlined label: a word's status, a badge.
    func chip(fill: Color = .card) -> some View {
        font(.system(.caption, design: .rounded).weight(.bold)).foregroundStyle(Color.ink)
            .padding(.horizontal, 9).padding(.vertical, 3)
            .background(fill, in: Capsule()).overlay(Capsule().strokeBorder(Color.ink, lineWidth: 1.5))
    }

    /// A paper card: the card face, an ink outline and a thicker bottom edge, like a chunky button at rest.
    func paperCard(radius: CGFloat = 18, edge: CGFloat = 4) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(Color.card, in: shape)
            .overlay(shape.strokeBorder(Color.ink, lineWidth: 2))
            .background(shape.fill(Color.ink).offset(y: edge))
            .padding(.bottom, edge)
    }

    /// A note card (D70: the only place with ruled lines): lined paper, a red margin, a strip of tape.
    /// The rules sit under the note's lines: `text` is the note's font, `label` the small heading above it
    /// (nil when there's none), so the spacing follows the real line height at any Dynamic Type size.
    func noteCard(text: UIFont = .hand(26, relativeTo: .body), label: UIFont? = .hand(18, relativeTo: .caption1)) -> some View {
        let top: CGFloat = 10, line = text.lineHeight
        let first = top + (label?.lineHeight ?? 0) + text.ascender + 3  // just under the first line's baseline
        return fontDesign(nil)  // the app-wide rounded design would otherwise replace the handwriting
            .padding(.leading, 40).padding(.trailing, 14).padding(.vertical, top)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                Canvas { g, size in
                    var y = first
                    while y < size.height - 2 {
                        g.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.ruled))
                        y += line
                    }
                    g.fill(Path(CGRect(x: 28, y: 0, width: 2, height: size.height)), with: .color(.margin))
                }
            }
            .paperCard(radius: 14)
            .overlay(alignment: .top) {
                Rectangle().fill(Color.highlighter.opacity(0.75))
                    .frame(width: 64, height: 18)
                    .rotationEffect(.degrees(-4))
                    .offset(x: -70, y: -9)
                    .accessibilityHidden(true)
            }
    }
}

/// A chunky progress bar: an ink-outlined track filled with highlighter; it glides with the move spring (D88).
struct InkProgress: View {
    let value: Double
    let total: Double
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        GeometryReader { geo in
            let share = total > 0 ? min(max(value / total, 0), 1) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(Color.card)
                Capsule().fill(Color.highlighter).frame(width: max(geo.size.width * share, share > 0 ? 14 : 0))
                Capsule().strokeBorder(Color.ink, lineWidth: 2)
            }
        }
        .frame(height: 14)
        .animation(Motion.move(reduce), value: value)
        .accessibilityElement()
        .accessibilityValue("\(Int(value)) of \(Int(total))")
    }
}
