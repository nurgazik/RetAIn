import SwiftUI
import UIKit

// Look and feel v2 (D100, amends D70): calm and illustration-led. Warm paper, flat white cards with a soft
// shadow and no outlines, one flat ink-blue button per screen, highlighter yellow as the accent. New York (the
// system serif) for titles, words and sentences; SF Pro for the rest. Every colour has a light and a dark value
// (dark is still the D70 palette, unreviewed). Native chrome (tab bar, navigation bar, sheets) stays Apple's.

extension Color {
    private static func pair(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(rgb: dark) : UIColor(rgb: light) })
    }
    static let paper = pair(0xFAF7F0, 0x1B1915)        // the screen behind everything
    static let card = pair(0xFFFFFF, 0x29261F)         // cards and the light buttons' face
    static let ink = pair(0x2B3A55, 0xD8D0BA)          // main text
    static let inkSoft = pair(0x5F6878, 0xA9A290)      // secondary text on paper
    static let inkFaint = pair(0x9AA0AB, 0x7A7466)     // captions, counts
    static let hairline = pair(0xE4DDCC, 0x3A362E)     // the light buttons' and chips' thin border
    static let track = pair(0xEAE4D6, 0x37332B)        // an empty progress track
    static let brand = pair(0x2B4C7E, 0x3E64A2)        // ink blue: the main button, fills (white text on it)
    static let brandText = pair(0x2B4C7E, 0x9DBCF0)    // ink blue as text or line work on paper
    static let highlighter = pair(0xF5CF4A, 0xD9B43A)  // the accent: progress, highlights
    static let highlighterSoft = pair(0xFBEDB3, 0x5A4C1E) // a pale wash of it
    static let highlighterDeep = pair(0xE2B52A, 0xB8952B) // the highlighter stroke's second pass (HighlighterProgress)
    static let pencil = pair(0xD3CAB6, 0x4A453A)        // the pencil line under the highlighter stroke
    static let onHighlighter = pair(0x1E2A3B, 0x1B1915) // text on highlighter: dark in both modes
    static let washDone = pair(0xFFF8E1, 0x332D1C)      // Today's shuffle at the goal (founder's frame, 2026-12-14)
    static let washBest = pair(0xF7EED1, 0x3D3520)      // … and on a new best day: a shade deeper
    static let done = pair(0x2A7F45, 0x2F8A4C)         // a button that just did its job (white text on it)
    // The pastel circles behind illustrations (D100), one per kind of exercise.
    static let blobBlue = pair(0xDDE7F3, 0x26323F)
    static let blobPeach = pair(0xFBE4D3, 0x3D2E25)
    static let blobLavender = pair(0xE8E3F3, 0x312C3D)
    static let blobMint = pair(0xDCEFE4, 0x233A2D)
}

/// Light or dark, set in Settings regardless of the phone's setting; System follows the phone. Kept in the app
/// group so the share sheet and the Safari action match the app.
enum Appearance: String, CaseIterable, Identifiable {
    case system, light, dark
    static let key = "appearance"
    var id: String { rawValue }
    var label: String { switch self { case .system: "System"; case .light: "Light"; case .dark: "Dark" } }
    var scheme: ColorScheme? { switch self { case .system: nil; case .light: .light; case .dark: .dark } }
}

extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(red: CGFloat(rgb >> 16 & 0xFF) / 255, green: CGFloat(rgb >> 8 & 0xFF) / 255,
                  blue: CGFloat(rgb & 0xFF) / 255, alpha: 1)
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

/// A flat button (D100): the main one filled ink blue, the rest a white face with a thin border; a press dims and
/// shrinks it slightly.
struct FlatButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, destructive, done }   // done: green for a moment after it worked
    var kind: Kind = .primary
    var height: CGFloat = 54
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let filled = kind == .primary || kind == .done
        let face: Color = kind == .primary ? .brand : kind == .done ? .done : .card
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return configuration.label
            .font(.headline)
            .foregroundStyle(filled ? Color.white : kind == .destructive ? Color.red : Color.brandText)
            .padding(.horizontal, 16)   // room for a button sized to its label
            .frame(maxWidth: .infinity, minHeight: height)
            .background(face, in: shape)
            .overlay(shape.strokeBorder(filled ? Color.clear : Color.hairline, lineWidth: 1))
            .scaleEffect(pressed ? 0.98 : 1)
            .opacity(enabled ? (pressed ? 0.85 : 1) : 0.45)
            .animation(Motion.quick, value: pressed)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: pressed) { _, now in now }   // D88
    }
}

/// A secondary action as plain text (D100: one flat ink-blue button per screen, other actions as plain text): ink
/// blue, or red for a destructive one; a press dims it.
struct TextButtonStyle: ButtonStyle {
    var destructive = false
    var height: CGFloat = 44
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(destructive ? Color.red : Color.brandText)
            .frame(maxWidth: .infinity, minHeight: height)
            .contentShape(Rectangle())
            .opacity(enabled ? (configuration.isPressed ? 0.5 : 1) : 0.45)
            .animation(Motion.quick, value: configuration.isPressed)
    }
}

/// One idea on a screen (D100): a drawing, a New York title, a line under it. Empty states and checkpoints.
struct IllustratedMessage: View {
    let image: String
    let title: String
    var message: String? = nil
    var maxHeight: CGFloat = 150

    var body: some View {
        VStack(spacing: 10) {
            Image(image).resizable().scaledToFit().frame(maxHeight: maxHeight).accessibilityHidden(true)
            Text(title).font(.system(.title2, design: .serif).bold()).foregroundStyle(Color.ink)
                .multilineTextAlignment(.center)
            if let message {
                Text(message).font(.callout).foregroundStyle(Color.inkSoft).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

/// A failed request shown as an error, not as loose red text (founder, Figma retain-029, 2026-12-15): a warning sign
/// and the message on a soft red card, and Try again when the step can simply be redone.
struct ErrorNote: View {
    let message: String
    var retry: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.red).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(message).font(.callout).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                if let retry {
                    Button("Try again", action: retry).font(.callout.weight(.semibold)).foregroundStyle(Color.brandText)
                        .accessibilityIdentifier("error-retry")
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.red.opacity(0.25)))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("error-note")
    }

    /// Plain words for a failed call: no connection says so; anything else keeps its own message.
    static func say(_ error: Error) -> String {
        let offline: [URLError.Code] = [.notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotConnectToHost,
                                        .cannotFindHost, .dataNotAllowed, .secureConnectionFailed]
        if let e = error as? URLError, offline.contains(e.code) { return "Can’t reach RetAIn. Check your connection." }
        return error.localizedDescription
    }
}

/// Numbers side by side with thin rules between them (D100; the end screen's sketch): each a New York number, its
/// label, and an optional third line. At accessibility text sizes they stack as rows, so labels don't break mid-word.
struct StatColumns: View {
    struct Column { let value: String; let label: String; var note: String? = nil }
    let columns: [Column]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(columns.enumerated()), id: \.offset) { i, c in
                    if i > 0 { Rectangle().fill(Color.hairline).frame(height: 1) }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.value).font(.system(.title3, design: .serif).bold()).foregroundStyle(Color.ink)
                        Text(c.label + (c.note.map { " · \($0)" } ?? "")).font(.caption).foregroundStyle(Color.inkSoft)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
        } else {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(columns.enumerated()), id: \.offset) { i, c in
                    if i > 0 { Rectangle().fill(Color.hairline).frame(width: 1).padding(.vertical, 2) }
                    VStack(spacing: 2) {
                        Text(c.value).font(.system(.title3, design: .serif).bold()).foregroundStyle(Color.ink)
                            .lineLimit(1).minimumScaleFactor(0.7)
                        Text(c.label).font(.caption).foregroundStyle(Color.inkSoft).multilineTextAlignment(.center)
                        if let n = c.note { Text(n).font(.caption2).foregroundStyle(Color.inkFaint) }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// A row card with a drawing on the left (D100), as Practice's "Or pick one" cards: title, a line under it, a chevron.
struct IllustratedRow: View {
    let image: String
    let title: String
    let subtitle: String
    var chevron = true

    var body: some View {
        HStack(spacing: 14) {
            Image(image).resizable().scaledToFit().frame(width: 76, height: 54).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).foregroundStyle(Color.ink)
                Text(subtitle).font(.subheadline).foregroundStyle(Color.inkSoft)
                    .lineSpacing(2).fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if chevron {
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkFaint)
            }
        }
    }
}

/// A whole card as a button (D100): it shrinks slightly while pressed.
struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(Motion.quick, value: configuration.isPressed)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: configuration.isPressed) { _, now in now }   // D88
    }
}

extension View {
    /// A native list or form on paper: cream rows (give each row `.listRowBackground(Color.card)`), the
    /// system's swipe actions, search and pull-to-refresh untouched.
    func notebookList() -> some View {
        scrollContentBackground(.hidden).background(Color.paper)
    }

    /// A small label: a word's status, a badge.
    func chip(fill: Color = .card) -> some View {
        font(.caption.weight(.semibold)).foregroundStyle(Color.inkSoft)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(fill, in: Capsule()).overlay(Capsule().strokeBorder(Color.hairline, lineWidth: 1))
    }

    /// A card (D100): white, rounded, lifted off the paper by a soft shadow; no outline.
    func paperCard(radius: CGFloat = 22, fill: Color = .card) -> some View {
        background(fill, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: Color(red: 43 / 255, green: 58 / 255, blue: 85 / 255).opacity(0.05), radius: 1, y: 1)
            .shadow(color: Color(red: 43 / 255, green: 58 / 255, blue: 85 / 255).opacity(0.07), radius: 14, y: 10)
    }

    /// A note card: the user's own words on a card, marked by a short highlighter stripe on the left.
    func noteCard() -> some View {
        padding(.leading, 22).padding(.trailing, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .overlay(alignment: .leading) {
                Capsule().fill(Color.highlighter).frame(width: 4).padding(.vertical, 14).padding(.leading, 10)
                    .accessibilityHidden(true)
            }
            .paperCard(radius: 18)
    }
}

/// The exercises' progress (founder's pick, Figma retain-024 concept 1, 2026-12-14): a highlighter swipe along a pencil
/// line, with a chisel tip and a lighter second pass inside, instead of a plain bar. It grows with the move spring (D88).
struct HighlighterProgress: View {
    let value: Double
    let total: Double
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        let share = total > 0 ? min(max(value / total, 0), 1) : 0
        ZStack {
            PencilLine().stroke(Color.pencil, style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            HighlighterSwipe(share: share, inner: false).fill(Color.highlighter)
            HighlighterSwipe(share: share, inner: true).fill(Color.highlighterDeep.opacity(0.3))
        }
        .frame(height: 20)
        .animation(Motion.move(reduce), value: share)
        .accessibilityElement()
        .accessibilityLabel("Today's progress")
        .accessibilityValue("\(Int(value)) of \(Int(total))")
    }

    /// The faint line the stroke runs along, a little uneven, as drawn by hand.
    private struct PencilLine: Shape {
        func path(in r: CGRect) -> Path {
            Path { p in
                p.move(to: .init(x: 2, y: 14))
                p.addCurve(to: .init(x: r.width - 2, y: 13.8), control1: .init(x: r.width * 0.3, y: 13.2),
                           control2: .init(x: r.width * 0.6, y: 14.8))
            }
        }
    }

    /// The swipe, as wide as the share: square start, slanted chisel end. inner: the lighter pass inside it.
    private struct HighlighterSwipe: Shape {
        var share: Double
        let inner: Bool
        var animatableData: Double { get { share } set { share = newValue } }

        func path(in r: CGRect) -> Path {
            guard share > 0 else { return Path() }
            let w = min(r.width - 2, max(14, r.width * share)), t: CGFloat = 3, b: CGFloat = 17
            return Path { p in
                if inner {
                    p.move(to: .init(x: 4, y: t + 3)); p.addLine(to: .init(x: w * 0.7, y: t + 2.2))
                    p.addLine(to: .init(x: w * 0.72, y: b - 3.5)); p.addLine(to: .init(x: 3.5, y: b - 3))
                } else {
                    p.move(to: .init(x: 1.5, y: t + 1.5)); p.addLine(to: .init(x: w - 2, y: t))
                    p.addLine(to: .init(x: w, y: b - 1)); p.addLine(to: .init(x: 0.5, y: b))
                    p.addCurve(to: .init(x: 1.5, y: t + 1.5), control1: .init(x: -0.3, y: b - 5), control2: .init(x: 0.3, y: t + 5))
                }
                p.closeSubpath()
            }
        }
    }
}
