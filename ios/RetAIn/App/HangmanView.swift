import SwiftUI

/// Hangman (D69): guess the word letter by letter from its meaning, with 6 lives, the same for every
/// word so games compare. The phone plays; the finished game's guess log goes to the server, which
/// re-checks it, stores it (stats, later leaderboards) and counts it on the schedule.
struct HangmanGame: Equatable {
    static let lives = 6
    static let keys = Array("abcdefghijklmnopqrstuvwxyz")
    let word: String
    private(set) var guesses: [Character] = []

    private var chars: [Character] { Array(word.lowercased()) }
    var letters: Set<Character> { Set(chars.filter(Self.keys.contains)) }
    var wrong: Int { guesses.filter { !letters.contains($0) }.count }
    var won: Bool { letters.isSubset(of: guesses) }
    var lost: Bool { wrong >= Self.lives }
    var over: Bool { won || lost }
    /// A keyboard letter (spaces, hyphens and the like are shown from the start).
    func isKey(_ i: Int) -> Bool { Self.keys.contains(chars[i]) }
    func shown(_ i: Int) -> Bool { !isKey(i) || guesses.contains(chars[i]) }
    /// Letters revealed so far (for the right-letter haptic, D88).
    var shownCount: Int { letters.intersection(guesses).count }
    /// Cells for the word's letters (spaces and hyphens excluded): the hint's blanks.
    var letterCount: Int { chars.filter(Self.keys.contains).count }

    /// → whether the letter is in the word; repeats and guesses after the end are ignored.
    @discardableResult mutating func guess(_ c: Character) -> Bool {
        guard !over, !guesses.contains(c) else { return false }
        guesses.append(c)
        return letters.contains(c)
    }
}

struct HangmanCard: View {
    let item: PracticeItem
    var error: String? = nil   // shown in the result; with Try again when the game didn't save
    let onFinish: (HangmanGame, Bool, Double) async -> Bool  // the game, hint used, seconds → saved
    let onOpenCard: () -> Void
    let onNext: () -> Void

    @State private var game: HangmanGame
    @State private var hinted = false
    @State private var started = Date()
    @State private var finishing = false
    @State private var seconds = 0.0      // the finished game's time, kept for Try again
    @State private var unsaved = false    // the server didn't take the finished game
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(item: PracticeItem, error: String? = nil, onFinish: @escaping (HangmanGame, Bool, Double) async -> Bool,
         onOpenCard: @escaping () -> Void, onNext: @escaping () -> Void) {
        self.item = item; self.error = error; self.onFinish = onFinish; self.onOpenCard = onOpenCard; self.onNext = onNext
        _game = State(initialValue: HangmanGame(word: item.word))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                ExerciseLabel(kind: .hangman)   // D100
                Spacer()
                lives
            }
            tiles.frame(maxWidth: .infinity)
            clueCard
            if game.over {
                result
            } else if !hinted, item.fill != nil {
                Button {
                    withAnimation(Motion.quick(reduceMotion)) { hinted = true }   // the hint unfolds (D88)
                    EventQueue.shared.hinted(exercise: "hangman", wordId: item.wordId, detail: "sentence")
                } label: { Label("Hint", systemImage: "lightbulb").frame(maxWidth: .infinity) }
                    .buttonStyle(FlatButtonStyle(kind: .secondary)).accessibilityIdentifier("hangman-hint")
            }
            keyboard
        }
        .padding()
    }

    // MARK: pieces

    /// The clue in one card, as labelled rows like Fill in the word's (founder's pick "B", retain-032, 2026-12-18):
    /// the meaning and your note from the start; the hint adds the sentence under a hairline. Blanks are the word's
    /// dusty cells; once the game is over the note shows the word.
    private var clueCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            CardRow(label: "Meaning") {
                Text(item.definition).font(.callout).foregroundStyle(Color.inkSoft)
            }
            if let note = item.note, !note.isEmpty {
                let hidden = YourNote.hidingWord(note, word: item.word)
                CardRow(label: "Your note") {   // handwritten, as on the note card (D70)
                    Group {
                        if !game.over && hidden.contains("_____") {
                            FillSentence(text: hidden, letters: game.letterCount, gap: .blank, font: Self.noteFont)
                        } else {
                            Text(game.over ? note : hidden).font(Self.noteFont)
                        }
                    }
                    .foregroundStyle(Color.brandText)
                }
                .accessibilityIdentifier("practice-note")
            }
            if hinted, !game.over, let text = item.fill?.text {
                Rectangle().fill(Color.hairline).frame(height: 1).accessibilityHidden(true)
                CardRow(label: "In a sentence") {
                    FillSentence(text: text, letters: item.fill?.letters ?? game.letterCount, gap: .blank,
                                 font: .system(.body, design: .serif))
                }
                .accessibilityIdentifier("hangman-sentence")
                .transition(.opacity)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .paperCard(radius: 18)
    }

    private static let noteFont = Font.system(.body, design: .serif).italic()

    private var lives: some View {
        HStack(spacing: 4) {
            ForEach(0..<HangmanGame.lives, id: \.self) { i in
                Image(systemName: "sparkle")
                    .foregroundStyle(i < HangmanGame.lives - game.wrong ? Color.highlighter : Color.inkSoft.opacity(0.3))
            }
        }
        .font(.callout)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(HangmanGame.lives - game.wrong) lives left")
    }

    /// Most cells on one row (UX-30): 12 at 24 pt fit the narrowest phone (375 pt).
    static let rowCells = 12

    /// UX-30: a word over `rowCells` letters wraps onto rows of even length, each at most `rowCells`; a phrase breaks
    /// after a space when there is one (rows then fill greedily, word by word). Returns each row's cell range.
    static func rows(_ word: String) -> [Range<Int>] {
        let chars = Array(word), n = chars.count
        guard n > rowCells else { return [0..<n] }
        let spaces = chars.indices.filter { chars[$0] == " " }
        if !spaces.isEmpty {   // break after spaces, as long as no row gets too long
            var out: [Range<Int>] = [], start = 0, lastBreak: Int?
            for i in 0...n {
                if i == n || i - start >= rowCells {
                    guard i == n || lastBreak != nil else { break }   // one word too long: fall back to even rows
                    let end = i == n ? n : lastBreak!
                    out.append(start..<end); start = end; lastBreak = nil
                    if i == n { return out }
                }
                if i < n, chars[i] == " " { lastBreak = i + 1 }
            }
        }
        let count = (n + rowCells - 1) / rowCells, base = n / count, extra = n % count
        var out: [Range<Int>] = [], start = 0
        for r in 0..<count { let len = base + (r < extra ? 1 : 0); out.append(start..<start + len); start += len }
        return out
    }

    /// The word's cells over the shared stardust tiles (D65); wrong guesses thicken the mist. Long words wrap (UX-30).
    private var tiles: some View {
        let shown = Array(item.word)
        let n = shown.count
        let cell: CGFloat = n <= 9 ? 30 : 24
        return VStack(spacing: 8) {
            ForEach(Self.rows(item.word), id: \.lowerBound) { row in
                HStack(spacing: 3) {
                    ForEach(row, id: \.self) { i in
                        ZStack {
                            Text("Mg").fixedSize().hidden()  // a line's height, so cells sit like text
                            if game.shown(i) || game.lost {
                                Text(String(shown[i])).fixedSize()
                                    .foregroundStyle(game.won ? Color.brandText : game.shown(i) ? Color.primary : .red)
                                    .transition(.scale(scale: 0.2).combined(with: .opacity))
                            }
                        }
                        .frame(width: cell)
                    }
                }
                .background {
                    Stardust(empty: row.map { game.isKey($0) && !game.shown($0) && !game.lost },
                             tiles: row.map(game.isKey), cell: cell, gutter: 3,
                             mist: Double(game.wrong) / Double(HangmanGame.lives), still: reduceMotion)
                }
            }
        }
        .font(.system(size: cell * 0.9, weight: game.won ? .bold : .regular, design: .serif)).fontDesign(.serif)
        .highlighterSweep(game.won)   // D88: a won word gets the right answer's highlighter stroke
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: game.guesses)
        // D88: no shake; a wrong letter dims a life, thickens the mist and flattens its key, with the error haptic.
        // A right letter ticks (selection); the win is the success haptic.
        .sensoryFeedback(.notThisTime, trigger: game.wrong)
        .sensoryFeedback(.ticked, trigger: game.shownCount) { old, new in new > old && !game.won }
        .sensoryFeedback(.gotIt, trigger: game.won) { _, now in now }
        .contentShape(Rectangle())
        .onTapGesture { if game.over { onOpenCard() } }  // the word's card, as in fill-in (D65)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(game.over ? item.word : "\(n) letters")
        .accessibilityIdentifier("hangman-word")
    }

    private var result: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Founder, 2026-12-15: no wrong-guess count (the lives say it) and no "tap the word" caption.
            VerdictTitle(title: game.won ? "You got it!" : "Out of lives", tone: game.won ? .right : .wrong)
            if let error { ErrorNote(message: error, retry: unsaved && !finishing ? { finish() } : nil) }
            Button { onNext() } label: { Text("Next").frame(maxWidth: .infinity) }
                .buttonStyle(FlatButtonStyle()).disabled(finishing)
        }
        .accessibilityIdentifier("hangman-result")
    }

    private var keyboard: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 8) {
            ForEach(HangmanGame.keys, id: \.self) { c in
                let used = game.guesses.contains(c), hit = game.letters.contains(c)
                Button { tap(c) } label: {
                    Text(String(c).uppercased()).font(.system(.title3).weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(used ? (hit ? Color.onHighlighter : Color.inkSoft.opacity(0.5)) : Color.ink)
                }
                .buttonStyle(KeyStyle(state: used ? (hit ? .hit : .miss) : .open))
                .disabled(used || game.over || finishing)
                .accessibilityIdentifier("hangman-key-\(c)")
            }
        }
    }

    private func tap(_ c: Character) {
        game.guess(c)
        guard game.over else { return }
        seconds = Date().timeIntervalSince(started)
        finish()
    }

    /// Sends the finished game; again from Try again if it didn't save.
    private func finish() {
        finishing = true
        Task { unsaved = !(await onFinish(game, hinted, seconds)); finishing = false }
    }
}

/// A hangman key (D70): a small chunky key; a right letter turns highlighter, a wrong one goes flat.
private struct KeyStyle: ButtonStyle {
    enum State { case open, hit, miss }
    let state: State

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        let raised = state != .miss
        return configuration.label
            .background(state == .hit ? Color.highlighter : state == .miss ? Color.paper : Color.card, in: shape)
            .overlay(shape.strokeBorder(Color.hairline.opacity(raised ? 1 : 0), lineWidth: 1))
            .scaleEffect(configuration.isPressed && raised ? 0.95 : 1)
            .animation(.spring(response: 0.15, dampingFraction: 0.6), value: configuration.isPressed)
    }
}
