import SwiftUI

/// Daily practice (D53, D56, D60; diagrams/flow-daily-session.md, flow-fill-in-the-word.md, flow-hangman.md,
/// flow-use-it-or-explain-it.md). The tab opens on today's practice (D85; `DailySession`): 5 of each exercise (D101),
/// each turn the exercise least done today (D99; ties fill-in → hangman → use it, so alone it cycles), an end screen,
/// then Keep going in turns of 3. The tab shows the two ways to reach today's goal: Today's shuffle (the session,
/// recommended; its card carries the day's progress) and "Or pick one", a tile per exercise that starts it alone (D98,
/// amends D86), in rounds of 5 with a checkpoint between them; its stroke is its share of the goal. No list of today's
/// words (D86).
/// One list, no limit (D66): every learning word, due ones first. Each exercise claims its own rounds of 5 (D79), so the
/// three usually see different words; the session takes one word at a time from each.
enum PracticeExercise: String, Hashable {
    case fill, write, hangman   // write: "Use it or explain it" (D78), answered by a sentence or an explanation

    /// Whether this word still has this exercise to do today.
    func pending(_ item: PracticeItem) -> Bool {
        item.status == "learning" && !done(item) && (self != .fill || item.fill != nil)
    }
    /// Whether this word has had this exercise today.
    func done(_ item: PracticeItem) -> Bool {
        switch self {
        case .fill: item.attempts.fill != nil
        case .write: item.attempts.write != nil || item.attempts.meaning != nil
        case .hangman: item.attempts.hangman != nil
        }
    }

    /// The next word to do in this exercise, if any: only words this exercise has claimed (D79; the server picks
    /// them, words no exercise has had today first), from its earliest unfinished round. Inside the round the order is
    /// shuffled (D72), fixed for the day (seeded by day, exercise and word), so reopening the app doesn't reorder it.
    /// An empty `day` keeps list order (tests).
    func next(_ items: [PracticeItem], day: String = "") -> Int? {
        let mine = items.indices.filter { pending(items[$0]) && round(items[$0]) != nil }
        guard let current = mine.compactMap({ round(items[$0]) }).min() else { return nil }
        let inRound = mine.filter { round(items[$0]) == current }
        guard !day.isEmpty else { return inRound.first }
        return inRound.min { rank(items[$0], day) < rank(items[$1], day) }
    }

    /// Words this exercise can still claim in a next round: in the set but not claimed by it, plus the
    /// words of the list not yet in the set (`left`). More than none → the session claims its next round.
    func more(_ set: PracticeSet) -> Int {
        set.items.filter { pending($0) && round($0) == nil }.count + set.left
    }

    private func round(_ item: PracticeItem) -> Int? { item.rounds?[rawValue] }

    /// Whether this exercise has anything left today: a word ready now or one it can still claim.
    func available(_ set: PracticeSet) -> Bool { next(set.items) != nil || more(set) > 0 }

    /// Its card under today's practice (D98) and its header in the exercise.
    var title: String {
        switch self { case .fill: "Fill in the word"; case .hangman: "Hangman"; case .write: "Use it or explain it" }
    }
    /// The checkpoint once its share of today's goal is in (founder, 2026-12-15), and the button that goes on for fun.
    var doneForToday: String {
        switch self { case .fill: "Fill-ins done for today"; case .hangman: "Hangman done for today"
                      case .write: "Sentences done for today" }
    }
    var moreForFun: String { self == .hangman ? "Keep playing for fun" : "Keep going for fun" }
    /// The SF Symbol on its card under today's practice.
    var icon: String {
        switch self { case .fill: "character.cursor.ibeam"; case .hangman: "textformat.abc"; case .write: "text.bubble" }
    }
    /// Its drawing (D100), in App/Illustrations.xcassets.
    var illustration: String {
        switch self { case .fill: "illo-fill"; case .hangman: "illo-hangman"; case .write: "illo-write" }
    }

    /// The exercises answered in a text field: the field and Check stay above the keyboard.
    var typesText: Bool { self != .hangman }
    /// What stays in view above the keyboard while typing (2026-12-18: the fill-in's Check was hidden under it).
    var keyboardTarget: String { self == .write ? "write-input" : "fill-check" }

    /// A fixed pseudo-random number for (day, exercise, word): FNV-1a, stable across launches.
    private func rank(_ item: PracticeItem, _ day: String) -> UInt64 {
        "\(day)|\(self)|\(item.wordId)".utf8.reduce(14695981039346656037) { ($0 ^ UInt64($1)) &* 1099511628211 }
    }
}

/// Today's practice (D85, D101; diagrams/flow-daily-session.md): 5 of each exercise a day, or fewer for an exercise that
/// has fewer words (D101's point 8: no other exercise takes its share). Worked out from today's answers, never stored
/// (D74), so reopening the app resumes it; an answer counts toward its own exercise's 5, whichever way it was reached.
/// Past an exercise's 5 is free practice: it earns no XP and doesn't move the goal.
struct DailySession {
    static let each = 5                                                 // D101: today's goal per exercise
    static let cycle: [PracticeExercise] = [.fill, .hangman, .write]   // fastest first: the bar moves early (D85)
    let practice: PracticeSet

    /// One exercise's answers today: one per word.
    func done(_ e: PracticeExercise) -> Int { practice.items.filter(e.done).count }
    /// What one exercise can still do today: its words in the set, plus words not yet in it (`left`, assumed to get a
    /// fill-in sentence).
    func open(_ e: PracticeExercise) -> Int { practice.items.filter(e.pending).count + practice.left }
    /// One exercise's share of today's goal: 5, or what it has if less.
    func target(_ e: PracticeExercise) -> Int { min(Self.each, done(e) + open(e)) }
    /// One exercise's answers toward the goal: past its share they are free practice.
    func counted(_ e: PracticeExercise) -> Int { min(done(e), target(e)) }
    /// Answers toward today's goal.
    var done: Int { Self.cycle.reduce(0) { $0 + counted($1) } }
    /// Every answer today, free practice included: Keep going counts these.
    var answered: Int { Self.cycle.reduce(0) { $0 + done($1) } }
    /// Exercises still possible today: each exercise once per word.
    var open: Int { Self.cycle.reduce(0) { $0 + open($1) } }
    var goal: Int { Self.cycle.reduce(0) { $0 + target($1) } }
    var reached: Bool { done >= goal }
    /// About 27 s an exercise: the founder's mean answer times (fill-in 16, hangman 35, use it 30; n = 202).
    var minutes: Int { max(1, Int((Double(goal) * 27 / 60).rounded())) }
    /// The exercise least done today first, ties in the cycle's order (D99, amends D85's fixed cycle): the session alone
    /// still cycles, and after one exercise practised alone it catches up the others.
    var order: [PracticeExercise] {
        Self.cycle.enumerated().sorted {   // the shortest stroke first (D101); past the goal, the fewest answers
            (counted($0.element), done($0.element), $0.offset) < (counted($1.element), done($1.element), $1.offset)
        }.map(\.element)
    }
    /// Words with a miss today (any exercise): they come back tomorrow.
    var missed: [PracticeItem] {
        practice.items.filter { i in
            let a = i.attempts
            return a.fill?.correct == 0 || a.hangman?.correct == 0 || a.write?.verdict == "wrong" || a.meaning?.verdict == "wrong"
        }
    }
    /// Words with at least one exercise today.
    var words: Int { practice.items.filter { i in Self.cycle.contains { $0.done(i) } }.count }
}

struct PracticeView: View {
    var openProfile: () -> Void = {}
    @State private var points: Points?               // D76: today's XP against the best day, at the top
    @State private var gained: Int?                  // what the last answer added, shown for a moment
    @State private var set: PracticeSet?
    @State private var error: String?
    @State private var loading = false
    /// Where today's practice paused: the 15 done, a Keep-going cycle of 3 done, or nothing left at all.
    enum Stop { case goal, extra, empty }
    /// What's pushed over the tab: today's practice (D85) or one exercise alone (D98).
    enum Route: Hashable { case session, one(PracticeExercise) }
    @State private var route: Route?                  // nil: the tab
    @State private var sessionKind: PracticeExercise? // the session's card on screen
    /// The exercise on screen, in either route.
    private var exercise: PracticeExercise? {
        switch route { case .one(let k): k; case .session: sessionKind; case nil: nil }
    }
    @State private var stop: Stop?
    @State private var extraUntil: Int?              // Keep going: pause again at this many answers today
    @State private var dry: Set<PracticeExercise> = [] // claimed a round and got nothing: skipped this session
    @State private var preparing = false             // a round is being prepared
    @State private var shown: Int?                   // the word on screen (stays while a result is shown)
    @State private var answer = ""
    @State private var fillResult: FillResult?
    @State private var writeResult: WriteResult?
    @State private var hints = 0                     // "Use it or explain it" hints opened: 1 the meaning, 2 the note (D78)
    @State private var busy = false
    @State private var hinting = false
    @State private var misses = 0                    // wrong fill-in tries on this word: each shakes the gap (D65)
    @State private var wrongOpen = false             // a wrong try's verdict is up, until Try again (retain-033 "B")
    @State private var card: Word?                   // the solved word's card, opened from the gap (D65)
    @State private var inputError: String?
    @State private var appearedAt = Date()          // when the exercise on screen appeared: answers carry the time (D74)
    @State private var askReminder = false
    @FocusState private var typing: Bool
    private static let writeInput = PracticeExercise.write.keyboardTarget   // the sentence field + Check
    private static let fillCheck = PracticeExercise.fill.keyboardTarget     // the fill-in's Check
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            Group {
                if let set { content(set) }
                else if let error { ContentUnavailableView("Couldn't load practice", systemImage: "wifi.exclamationmark", description: Text(error)) }
                else { ProgressView("Preparing today's words…") }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.paper.ignoresSafeArea())   // D70: cream paper behind every screen
            .navigationTitle("Practice")   // no XP chip here: the card shows today's XP and the best day (2026-12-14)
            // The session and a single exercise are real pushed screens: the system back button and edge swipe come
            // with them. (Until 2026-11-16 exercises swapped in place behind a hand-made "<", which had no swipe.)
            .navigationDestination(item: $route) { r in
                Group {
                    switch r {
                    case .session: sessionScreen()
                    case .one(let kind): exerciseScreen(kind)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.paper.ignoresSafeArea())
                // One exercise alone: its name, small (long names don't fit a large title); the session: its own.
                .navigationTitle(Self.title(r)).navigationBarTitleDisplayMode(r == .session ? .large : .inline)
            }
            .onChange(of: route) { _, now in if now == nil { reset() } }   // back by button, swipe or code
            .task { await load() }
            .onChange(of: scenePhase) { _, p in if p == .active, set != nil { Task { await load() } } }
            .sheet(item: $card) { w in  // as the reader's word sheet (D48)
                WordCardView(word: w, surface: "practice", onStatus: { status in Task { await cardStatus(w, status) } }, onNote: { text in
                    let saved = try await RetAInClient.shared.setNote(w.id, text)
                    update(w.id) { $0.note = saved.note }
                    return saved
                })
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .alert("Remind you to practise each day?", isPresented: $askReminder) {
                Button("Remind me at 7 pm") { Task { await PracticeReminder.enable() } }
                Button("Not now", role: .cancel) {}
            } message: { Text("A short daily nudge. You can turn it off in Profile › Settings.") }
        }
    }

    @ViewBuilder private func content(_ set: PracticeSet) -> some View {
        if set.items.isEmpty && set.left == 0 {
            IllustratedMessage(image: "illo-notebook", title: "Nothing to practise",   // D100
                               message: "Add words in the Words tab.").padding(24)
        } else {
            // Today's goal owns the screen; below it the two ways to reach it, which both count (D98).
            let s = DailySession(practice: set)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    sessionCard(s)
                    Text("OR PICK ONE").font(.caption.bold()).foregroundStyle(.secondary).padding(.top, 20)
                    ForEach(DailySession.cycle, id: \.self) { kind in exerciseRow(kind, set, s) }
                    if let error = inputError { ErrorNote(message: error) }
                }
                .padding()
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    /// One exercise alone (D98): its words one by one, the checkpoint between rounds. The bar is this exercise's share
    /// of today's goal (its 5, D101), the same as its stroke on the tile; past it, it stays full (free practice).
    @ViewBuilder private func exerciseScreen(_ exercise: PracticeExercise) -> some View {
        if let set, shown == nil, exercise.next(set.items, day: set.day) == nil, exercise.more(set) > 0 {
            checkpoint(set, exercise)
        } else if let set, let i = shown ?? exercise.next(set.items, day: set.day) {
            let s = DailySession(practice: set)
            exerciseBody(exercise, set, i, progress: (s.counted(exercise), max(s.target(exercise), 1)))
        } else {
            Color.clear.task { leave() }   // nothing left in this exercise: back to the tab
        }
    }

    /// Today's practice (D85): the next card in the cycle, or where it paused.
    @ViewBuilder private func sessionScreen() -> some View {
        if let set, let stop {
            sessionEnd(set, stop)
        } else if let set, let k = sessionKind, let i = shown ?? k.next(set.items, day: set.day) {
            exerciseBody(k, set, i, progress: sessionProgress(DailySession(practice: set)))
        } else if let error = inputError {
            ErrorNote(message: error) { sessionStep() }
                .padding().frame(maxHeight: .infinity)
        } else {
            ProgressView("Getting your next words…")
        }
    }

    /// A pushed screen's title: the session's name, or the one exercise's.
    private static func title(_ r: Route) -> String {
        switch r { case .session: "Today’s shuffle"; case .one(let kind): kind.title }
    }

    /// The bar: towards the 15, then towards the end of the Keep-going cycle of 3.
    private func sessionProgress(_ s: DailySession) -> (done: Int, total: Int) {
        if let e = extraUntil { return (max(s.answered - (e - DailySession.cycle.count), 0), DailySession.cycle.count) }
        return (min(s.done, s.goal), max(s.goal, 1))
    }

    /// One exercise card under its progress row; the same in a single exercise and in today's practice. The row: the
    /// highlighter stroke, then today's XP and the best day as on the shuffle card (founder's Figma pick, 2026-12-14;
    /// replaces the top-right chip). A tap on the score opens Profile, as the chip's did.
    private func exerciseBody(_ exercise: PracticeExercise, _ set: PracticeSet, _ i: Int,
                              progress p: (done: Int, total: Int)) -> some View {
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    HighlighterProgress(value: Double(p.done), total: Double(p.total))
                    Button(action: openProfile) { ExerciseScore(points: points, gained: gained) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("exercise-score")
                }
                .padding(.horizontal).padding(.top, 4)
                ScrollViewReader { proxy in
                    ScrollView {
                        Group {
                            switch exercise {
                            case .fill: fillCard(set.items[i])
                            case .write: writeCard(set.items[i])
                            case .hangman: hangmanCard(set.items[i])
                            }
                        }
                        // The small name over the card only in the session, where it says which one came up; alone,
                        // the title says it.
                        .environment(\.exerciseLabelShown, route == .session)
                        .id("\(exercise.rawValue)-\(set.items[i].wordId)")   // a new card is a new page (D88)
                        .transition(reduceMotion ? .opacity : .asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .move(edge: .leading).combined(with: .opacity)))
                    }
                    .scrollDismissesKeyboard(.interactively)
                    // SwiftUI only scrolls a focused field until its caret peeks above the keyboard; the sentence
                    // and its Check button belong in view together (the field grows as it wraps, so again on typing)
                    .onChange(of: typing) { _, on in
                        guard on, exercise.typesText else { return }
                        Task {
                            try? await Task.sleep(for: .milliseconds(350))   // after the keyboard has come up
                            withAnimation { proxy.scrollTo(exercise.keyboardTarget, anchor: .bottom) }
                        }
                    }
                    .onChange(of: answer) { if typing, exercise.typesText { proxy.scrollTo(exercise.keyboardTarget, anchor: .bottom) } }
                }
                .task(id: "\(exercise.rawValue)-\(set.items[i].wordId)") {  // D74: this exercise appeared = shown
                    appearedAt = Date()
                    EventQueue.shared.shownInPractice(exercise: exercise.rawValue, wordId: set.items[i].wordId)
                }
            }
    }

    // MARK: fill in the word

    private func fillCard(_ item: PracticeItem) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            ExerciseLabel(kind: .fill)
            let lastWrong = item.fill?.wrong?.last
            // D65: the gap is the input; a hidden field behind it takes the typing. D70: sentence + meaning on a paper card
            VStack(alignment: .leading, spacing: 16) {
            FillSentence(text: item.fill?.text ?? "", letters: item.fill?.letters ?? 8, gap: gap(lastWrong),
                         misses: misses, active: typing, onTapWrong: { retry() },
                         onTapSolved: { Task { await openCard(item) } })
                .id(item.wordId)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture { if fillResult == nil { retry() } }
                .background {
                    TextField("Type the word", text: $answer)
                        .focused($typing)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .onSubmit { Task { await submitFill(item) } }
                        .foregroundStyle(.clear).tint(.clear)  // no text or caret of its own: the gap shows it
                        .frame(width: 1, height: 1).clipped().opacity(0.02)
                        .accessibilityIdentifier("fill-input")
                }
                .task(id: item.wordId) {   // the keyboard up on arrival. Focus asked for while the pushed screen
                    for _ in 0..<10 {      // is still sliding in is dropped, so ask until it holds (up to 1.5 s)
                        guard fillResult == nil, !Task.isCancelled else { return }
                        typing = true
                        try? await Task.sleep(for: .milliseconds(150))
                        if typing { return }
                    }
                }
            // The clues under a hairline, each under a small label (founder's pick "B", retain-031, 2026-12-17): the
            // sentence leads, the meaning and the note read as labelled rows, not prose run on after it.
            Rectangle().fill(Color.hairline).frame(height: 1).accessibilityHidden(true)
            CardRow(label: "Meaning") {
                Text(item.definition).font(.callout).foregroundStyle(Color.inkSoft)
            }
            if let note = item.note, !note.isEmpty {   // in the card, so the keyboard doesn't cover it
                let shown = fillResult == nil ? YourNote.hidingWord(note, word: item.word) : note  // blanked until solved
                CardRow(label: "Your note") {   // handwritten, as on the note card (D70)
                    Text(shown).font(.system(.body, design: .serif).italic()).foregroundStyle(Color.brandText)
                }
                .accessibilityIdentifier("practice-note")
            }
            }
            .padding(.horizontal, 16).padding(.vertical, 20)
            .paperCard()
            if let r = fillResult {
                resultBanner(ok: true, title: "Correct", detail: r.note.map(Text.init))
                nextButton()
            } else {
                // A wrong try (founder's pick "B", retain-033, 2026-12-18): a verdict like the right answer's, the
                // wrong word's meaning in it, and Try again in place of Next. With the options open, they are the retry.
                if wrongOpen, let w = lastWrong {
                    resultBanner(ok: false, title: "Not quite", detail: w.meaning.map {   // the near-miss, in italic serif
                        Text("\(Text(w.answer).font(.system(.body, design: .serif).italic())): \($0)")
                    } ?? Text("No dictionary meaning for this word.").foregroundStyle(Color.inkSoft))
                        .accessibilityIdentifier("fill-wrong")
                    if item.fill?.hint == nil {
                        Button { retry() } label: { Text("Try again").frame(maxWidth: .infinity) }
                            .buttonStyle(FlatButtonStyle())
                    }
                } else {
                    checkButton(disabled: answer.trimmingCharacters(in: .whitespaces).isEmpty) { await submitFill(item) }
                        .id(Self.fillCheck)
                }
                if let options = item.fill?.hint { hintPills(item, options) }
                else { hintButton { await askHint(item) } }
            }
            if let error = inputError { ErrorNote(message: error) }
        }
        .padding()
    }

    /// The user's own note on the word (D59), as on its card.
    @ViewBuilder private func yourNote(_ item: PracticeItem) -> some View {
        if let note = item.note, !note.isEmpty { YourNote(note: note) }
    }

    /// D58: the word among lookalikes; tapping one is the same as typing it and tapping Check.
    private func hintPills(_ item: PracticeItem, _ options: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Which one fits?").font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(options, id: \.self) { option in
                    let tried = item.fill?.wrong?.contains { $0.answer == option.lowercased() } ?? false
                    Button { answer = option; typing = false; Task { await submitFill(item) } } label: {
                        Text(option).font(.system(.body, design: .serif)).fontDesign(.serif).lineLimit(1).minimumScaleFactor(0.7)
                            .strikethrough(tried).frame(maxWidth: .infinity).padding(.vertical, 10)
                    }
                    .buttonStyle(FlatButtonStyle(kind: .secondary, height: 46)).disabled(busy || tried)
                    .accessibilityIdentifier("hint-option")
                }
            }
        }
    }

    private func hintButton(_ title: String = "Hint", _ action: @escaping () async -> Void) -> some View {
        Button { Task { await action() } } label: {
            HStack { if hinting { ProgressView().padding(.trailing, 4) }; Label(title, systemImage: "lightbulb") }
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(FlatButtonStyle(kind: .secondary)).disabled(hinting || busy)
    }

    // MARK: hangman (D69)

    private func hangmanCard(_ item: PracticeItem) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // The error shows in the card's result, by the game it is about (2026-12-15), with Try again if it didn't save.
            HangmanCard(item: item, error: inputError,
                        onFinish: { game, hint, seconds in await submitHangman(item, game, hint, seconds) },
                        onOpenCard: { Task { await openCard(item) } }, onNext: advance)
                .id(item.wordId)
        }
    }

    // MARK: use it or explain it (D78)

    /// The word alone: its meaning and the user's note stay hidden until a hint or the answer. Hint 1 shows the
    /// meaning, hint 2 the note (only when there is one). After a hint only a sentence counts, and the prompt shows it:
    /// "or explain what it means" is struck through. The server decides what the answer is and judges it.
    private func writeCard(_ item: PracticeItem) -> some View {
        let hasNote = !(item.note ?? "").isEmpty
        return VStack(alignment: .leading, spacing: 16) {
            ExerciseLabel(kind: .write)
            Text(item.word).font(.system(.largeTitle, design: .serif)).fontDesign(.serif).bold().foregroundStyle(Color.ink)
                .highlighterSweep(["natural", "right"].contains(writeResult?.verdict ?? ""))   // a right answer (D88)
                .accessibilityIdentifier("practice-word")
            if let r = writeResult {
                Text(answer).font(.system(.body, design: .serif)).fontDesign(.serif).padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .paperCard(radius: 18)
                verdictBanner(r.verdict, reason: r.reason, fix: r.fix)
                meaningList(r.meanings)
                if r.verdict == "wrong" {   // the full card, as the Words tab and the reader open it
                    Button { Task { await openCard(item) } } label: {
                        Label("Open the word card", systemImage: "character.book.closed").font(.callout.bold())
                    }
                    .buttonStyle(.plain).foregroundStyle(Color.brandText)
                    .accessibilityIdentifier("open-word-card")
                }
                yourNote(item)
                nextButton()
            } else {
                (Text("Use it in a sentence")
                    + Text(", or explain what it means").strikethrough(hints > 0)
                        .foregroundStyle(hints > 0 ? Color.secondary : Color.primary))
                    .font(.callout)
                    .accessibilityLabel(hints > 0 ? "Use it in a sentence. Explaining it no longer counts."
                                                  : "Use it in a sentence, or explain what it means")
                    .accessibilityIdentifier("write-prompt")
                if hints >= 1 {
                    Text(item.definition).font(.callout).foregroundStyle(Color.inkSoft).accessibilityIdentifier("hint-meaning")
                }
                if hints >= 2 { yourNote(item) }
                VStack(spacing: 16) {
                    TextField(hints > 0 ? "A sentence with “\(item.word)”" : "A sentence with “\(item.word)”, or what it means",
                              text: $answer, axis: .vertical)
                        .focused($typing)
                        .lineLimit(3...6).textFieldStyle(.plain).font(.system(.body, design: .serif)).fontDesign(.serif)
                        .padding(12).paperCard(radius: 18)
                        .accessibilityIdentifier("write-input")
                    checkButton(disabled: answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) { await submitWrite(item) }
                }
                .id(Self.writeInput)
                if hints == 0 {
                    hintButton("Show meaning") { showHint(item) }
                    Text("After this, only a sentence counts.").font(.caption).foregroundStyle(.secondary)
                } else if hints == 1, hasNote {
                    hintButton("Show my note") { showHint(item) }
                }
                Text(hints == 0 ? "A sentence earns more XP than an explanation. Dictation works too."
                                : "Hint used: a sentence now earns less XP. Dictation works too.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if let error = inputError { ErrorNote(message: error) }
        }
        .padding()
        .sensoryFeedback(trigger: writeResult) { _, r in   // D88: one haptic per verdict, on the frame it shows
            switch r?.verdict {
            case "natural", "right": .gotIt
            case "wrong": .notThisTime
            case nil: nil
            default: .nearly   // could be better, close
            }
        }
    }

    /// Every meaning on the word's card, shown after any answer (D78).
    private func meaningList(_ meanings: [String]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(meanings.count == 1 ? "MEANING" : "MEANINGS").font(.caption.bold()).foregroundStyle(.secondary)
            ForEach(Array(meanings.enumerated()), id: \.offset) { n, m in
                Text(meanings.count == 1 ? m : "\(n + 1). \(m)").font(.callout)
            }
        }
        .accessibilityIdentifier("meaning-list")
    }

    /// A judged answer: a sentence (D68: the verdict is about the word's meaning and usage only; when that's right,
    /// the corrected sentence is grammar polish ("Polished:"), not a mistake; otherwise it's the usage fix ("Try:"))
    /// or an explanation (D78: right / close / wrong, no fix).
    private func verdictBanner(_ verdict: String, reason: String?, fix: String? = nil) -> some View {
        let (title, tone): (String, VerdictTitle.Tone) = switch verdict {
        case "natural": ("Meaning correct", .right)   // a sentence
        case "right": ("Right", .right)
        case "close": ("Close", .nearly)
        case "wrong": ("Not quite right", .wrong)
        default: ("Could be better", .nearly)
        }
        return VStack(alignment: .leading, spacing: 8) {
            VerdictTitle(title: title, tone: tone)
            if let reason, !reason.isEmpty { Text(reason).font(.callout).foregroundStyle(Color.ink) }
            if let fix, !fix.isEmpty {
                Text(verdict == "natural" ? "Polished:" : "Try:").font(.callout).bold()
                MarkedFix(mine: answer, fixed: fix)   // what changed in the user's sentence, marked
            }
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .paperCard(radius: 16)
    }

    // MARK: the tab: today's practice (D85) and one exercise (D98)

    /// One exercise alone (D98): a tile of its own under "Or pick one"; the whole tile is the button. Its title and its
    /// share of today's goal as a highlighter stroke (D101, the founder's frames retain-025 to 027): no description,
    /// count or chevron. With nothing left today it is dimmed, with an ink-blue tick and why.
    private func exerciseRow(_ kind: PracticeExercise, _ set: PracticeSet, _ s: DailySession) -> some View {
        let open = kind.available(set)
        let counted = s.counted(kind), target = s.target(kind)
        let complete = target > 0 && counted >= target   // its share of today's goal is in: the tick (founder, 2026-12-15)
        return Button { Task { await start(kind) } } label: {
            HStack(spacing: 14) {
                Image(kind.illustration).resizable().scaledToFit()
                    .frame(width: 76, height: 54).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 6) {
                    Text(kind.title).font(.headline).foregroundStyle(Color.ink)
                    HighlighterProgress(value: Double(counted), total: Double(max(target, 1)))
                        .frame(maxWidth: 180).accessibilityHidden(true)
                    if !open { Text("Nothing left today").font(.footnote).foregroundStyle(Color.inkFaint) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if preparing { ProgressView() }
                else if !open || complete {
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .heavy))   // Figma tick: 11×9 path, 2.6 stroke
                        .foregroundStyle(Color.brandText).frame(width: 16, height: 16).accessibilityHidden(true)
                }
            }
            .padding(.vertical, 16).padding(.leading, 12).padding(.trailing, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .paperCard()
            .opacity(open ? 1 : 0.7)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(CardPressStyle()).disabled(!open || preparing)
        .accessibilityLabel("\(kind.title), \(counted) of \(target) today" + (open ? (complete ? ", done for today" : "") : ", nothing left today"))
        .accessibilityIdentifier("exercise-\(kind.rawValue)")
    }

    /// Between rounds of one exercise (D60, D98): the next five, or back to the tab.
    private func checkpoint(_ set: PracticeSet, _ exercise: PracticeExercise) -> some View {
        // Founder, 2026-12-15: once the exercise's share of today's goal is in, say it's done for today and let the
        // button hint, without saying "no XP", that more is just for fun. Before that, plainly the next round.
        let s = DailySession(practice: set)
        let done = s.counted(exercise) >= s.target(exercise)
        return VStack(spacing: 16) {   // D100: a drawing, a title, one ink-blue button, the other action as text
            IllustratedMessage(image: "illo-round", title: done ? exercise.doneForToday : "Round done")
                .padding(.bottom, 12)
            Button { Task { await nextRound(exercise) } } label: {
                HStack {
                    if preparing { ProgressView().padding(.trailing, 4) }
                    Text(done ? exercise.moreForFun : "Next round")
                }.frame(maxWidth: .infinity)
            }
            .buttonStyle(FlatButtonStyle()).disabled(preparing).accessibilityIdentifier("next-round")
            Button { leave() } label: { Label("Back to Practice", systemImage: "chevron.left") }
                .buttonStyle(TextButtonStyle()).accessibilityIdentifier("back-to-practice")
            if let error = inputError { ErrorNote(message: error) }
        }
        .padding().frame(maxHeight: .infinity)
    }

    /// Today's shuffle (D85, D99; the founder's frame "New Card", 2026-12-14): the recommended way to the goal, picking
    /// the exercise least done today. The whole card is the button (D100). The ring around the disc is today's 15; under
    /// the title, today's XP and the best day as a medal. At the goal the card turns cream, says "Done and dusted!" and the
    /// disc becomes a seal; it still taps through to Keep going. A day that is itself the best day (the server picks the
    /// earliest of equal days, so a tie is not one) drops today's XP and shows its number in the medal, tagged "new best".
    private func sessionCard(_ s: DailySession) -> some View {
        let open = s.open > 0
        let action = s.reached ? "Keep going" : s.done == 0 ? "Start" : "Continue · \(s.done) of \(s.goal)"
        let xp = points?.today ?? 0
        let best = points?.best
        let newBest = Points.isNewBest(points)
        let perfect = s.reached && points?.perfect == true   // D101: every answer at its exercise's top score
        let wash: Color = !s.reached ? .card : newBest || perfect ? .washBest : .washDone
        let art = !s.reached ? "illo-mixed" : newBest || perfect ? "illo-shuffle-best" : "illo-shuffle-done"
        return Button { startSession() } label: {
            VStack(spacing: 10) {
                Image(art).resizable().scaledToFit().frame(maxHeight: 140).accessibilityHidden(true)
                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(perfect ? "A perfect day!" : s.reached ? "Done and dusted!" : "Today’s shuffle")
                            .font(.system(.title2, design: .serif).weight(.semibold)).foregroundStyle(Color.ink)
                        HStack(spacing: 12) {
                            if !newBest { TodayXP(xp: xp) }
                            if let best { RecordMedal(xp: newBest ? xp : best.xp, isNew: newBest) }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(newBest ? "\(xp) XP today, a new best day"
                                            : "\(xp) XP today" + (best.map { ", best day \($0.xp)" } ?? ""))
                        .accessibilityIdentifier("session-xp")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if s.reached { DoneSeal() }
                    else { RingDisc(progress: s.goal > 0 ? Double(s.done) / Double(s.goal) : 0, busy: preparing) }
                }
            }
            .padding(.horizontal, 20).padding(.top, 14).padding(.bottom, 20)
            .frame(maxWidth: .infinity)
            .paperCard(fill: wash)
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(CardPressStyle())
        .disabled(!open || preparing)
        .accessibilityLabel(open ? action : "Today’s shuffle: nothing left to practise today")   // what a tap does
        .accessibilityHint(open ? "Today’s shuffle: we pick the next exercise for you" : "")
        .accessibilityIdentifier("session-start")
    }

    /// Where today's practice pauses (D85): the full end screen at the goal or when nothing is left;
    /// a light checkpoint after each Keep-going cycle of 3.
    private func sessionEnd(_ set: PracticeSet, _ stop: Stop) -> some View {
        let s = DailySession(practice: set)
        let finished = stop == .empty || s.open == 0
        return ScrollView {
            VStack(spacing: 16) {
                if stop == .extra && !finished {
                    IllustratedMessage(image: "illo-round", title: "+\(DailySession.cycle.count) more done",
                                       message: "\(s.answered) exercises today", maxHeight: 120)
                        .padding(.vertical, 12)
                } else {   // D100: the day's story, as the approved sketch
                    Image("illo-done").resizable().scaledToFit().frame(maxHeight: 200).accessibilityHidden(true)
                    Text(finished ? "That's everything for today" : "Done for today")
                        .font(.system(.largeTitle, design: .serif).bold()).foregroundStyle(Color.ink)
                        .multilineTextAlignment(.center).accessibilityIdentifier("session-done")
                    (Text("You practised ") + Text("\(s.words) word\(s.words == 1 ? "" : "s")").bold() + Text(" today"))
                        .font(.body).foregroundStyle(Color.inkSoft)
                    StatColumns(columns: [
                        .init(value: "\(s.answered)", label: s.answered == 1 ? "exercise" : "exercises"),
                        .init(value: points.map { "\($0.today)" } ?? "–", label: "XP today"),
                        .init(value: points.map { "\(max($0.best?.xp ?? 0, $0.today))" } ?? "–", label: "best day"),
                    ])
                    .padding(.vertical, 16).padding(.horizontal, 8)
                    .paperCard(radius: 18)
                    if !s.missed.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Back tomorrow").font(.headline).foregroundStyle(Color.ink)
                            FlowLayout(spacing: 8, lineSpacing: 8) {
                                ForEach(s.missed, id: \.wordId) { i in
                                    Text(i.word).font(.system(.body, design: .serif)).foregroundStyle(Color.ink)
                                        .padding(.horizontal, 14).padding(.vertical, 6)
                                        .background(Color.card, in: Capsule())
                                        .overlay(Capsule().strokeBorder(Color.hairline, lineWidth: 1))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 8)
                        .accessibilityElement(children: .combine)
                    }
                }
                VStack(spacing: 4) {   // one ink-blue button; the other choice as text (D100)
                    if !finished {
                        Button { keepGoing() } label: { Text("Keep going").frame(maxWidth: .infinity) }
                            .buttonStyle(FlatButtonStyle()).accessibilityIdentifier("keep-going")
                        Button { leave() } label: { Text("Finish") }
                            .buttonStyle(TextButtonStyle()).accessibilityIdentifier("session-finish")
                    } else {
                        Button { leave() } label: { Text("Finish").frame(maxWidth: .infinity) }
                            .buttonStyle(FlatButtonStyle()).accessibilityIdentifier("session-finish")
                    }
                }
                .padding(.top, 12)
            }
            .padding()
        }
    }

    // MARK: pieces

    private func checkButton(disabled: Bool, _ action: @escaping () async -> Void) -> some View {
        Button { typing = false; Task { await action() } } label: {
            HStack { if busy { ProgressView().padding(.trailing, 4) }; Text("Check") }.frame(maxWidth: .infinity)
        }
        .buttonStyle(FlatButtonStyle()).disabled(disabled || busy)
    }

    private func nextButton() -> some View {
        Button { advance() } label: { Text("Next").frame(maxWidth: .infinity) }
            .buttonStyle(FlatButtonStyle())
    }

    private func resultBanner(ok: Bool, title: String, detail: Text?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VerdictTitle(title: title, tone: ok ? .right : .wrong)
            if let detail { detail.font(.callout).foregroundStyle(Color.ink) }
        }
        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
        .paperCard(radius: 16)
    }

    /// What the gap shows: the word once solved (bold); the last wrong try while its verdict is up (tap: try
    /// again); otherwise what's typed so far, over the dust.
    private func gap(_ lastWrong: PracticeItem.Wrong?) -> FillSentence.Gap {
        if let r = fillResult { return .solved(r.expected ?? answer) }
        if wrongOpen, let w = lastWrong { return .wrong(w.answer) }
        return .typing(answer)
    }

    /// Try again: the verdict goes, the gap empties, the keyboard comes back.
    private func retry() {
        withAnimation(Motion.quick(reduceMotion)) { wrongOpen = false }
        answer = ""; typing = true
    }

    // MARK: actions

    private func load() async {
        guard !loading else { return }
        loading = true; defer { loading = false }
        do {
            let s = try await RetAInClient.shared.practiceToday()
            if let p = try? await RetAInClient.shared.points() { points = p }
            if s.day != set?.day { route = nil; shown = nil; fillResult = nil; writeResult = nil; hints = 0; answer = ""; wrongOpen = false }
            set = s; error = nil
        } catch { if set == nil { self.error = error.localizedDescription } }
    }

    private func submitFill(_ item: PracticeItem) async {
        busy = true; defer { busy = false }
        do {
            let r = try await RetAInClient.shared.practiceFill(wordId: item.wordId, answer: answer,
                                                            seconds: Date().timeIntervalSince(appearedAt))
            inputError = nil; shown = index(item); took(r.points)
            if r.correct {  // done; ✓ in the summary only if right first time (D58)
                withAnimation(Motion.quick(reduceMotion)) { fillResult = r }
                let firstTry = item.fill?.wrong?.isEmpty ?? true
                update(item.wordId) { $0.attempts.fill = .init(correct: firstTry ? 1 : 0, verdict: nil, reason: nil, fix: nil, answer: answer) }
            } else {  // try again: the word stays hidden; the wrong one goes in the blank
                let w = PracticeItem.Wrong(answer: r.answer ?? answer.lowercased(), meaning: r.meaning)
                let tried = (item.fill?.wrong ?? []).filter { $0.answer != w.answer } + [w]
                update(item.wordId) { $0.fill?.wrong = tried }
                answer = ""; misses += 1; typing = false
                withAnimation(Motion.quick(reduceMotion)) { wrongOpen = true }   // the verdict; Try again brings the keyboard
            }
        } catch { inputError = ErrorNote.say(error) }
    }

    /// → whether the game was saved; if not, the card offers Try again with the same game.
    private func submitHangman(_ item: PracticeItem, _ game: HangmanGame, _ hint: Bool, _ seconds: Double) async -> Bool {
        shown = index(item)  // the finished game stays on screen until Next
        do {
            let r = try await RetAInClient.shared.practiceHangman(wordId: item.wordId, guesses: game.guesses, hint: hint,
                                                                  seconds: seconds)
            inputError = nil; took(r.points)
            update(item.wordId) { $0.attempts.hangman = .init(correct: r.won ? 1 : 0, verdict: nil, reason: nil, fix: nil,
                                                             answer: String(game.guesses)) }
            return true
        } catch APIError.http(409, _) {
            // Already stored: an earlier send reached the server but its reply was lost (Try again after a timeout).
            inputError = nil
            if let p = try? await RetAInClient.shared.points() { took(p) }
            update(item.wordId) { $0.attempts.hangman = .init(correct: game.won ? 1 : 0, verdict: nil, reason: nil, fix: nil,
                                                             answer: String(game.guesses)) }
            return true
        } catch { inputError = "Couldn’t save this game. " + ErrorNote.say(error); return false }
    }

    /// An answer's reply carries the day's XP (D76): show what it added, then settle.
    private func took(_ new: Points?) {
        guard let new else { return }
        let added = points.map { new.day == $0.day ? new.today - $0.today : new.today } ?? 0
        withAnimation(Motion.move(reduceMotion)) { points = new }   // the total rolls (D88)
        guard added > 0 else { return }
        withAnimation(Motion.quick(reduceMotion)) { gained = added }   // "+N" rises in…
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(Motion.fade) { if gained == added { gained = nil } }   // …and fades
        }
    }

    private func askHint(_ item: PracticeItem) async {
        hinting = true; defer { hinting = false }
        let asked = EventQueue.now()
        do {
            let r = try await RetAInClient.shared.practiceHint(wordId: item.wordId)
            inputError = nil
            withAnimation(Motion.quick(reduceMotion)) { update(item.wordId) { $0.fill?.hint = r.options } }   // pills unfold (D88)
            let shown = (try? JSONEncoder().encode(r.options)).flatMap { String(data: $0, encoding: .utf8) }
            EventQueue.shared.hinted(exercise: "fill", wordId: item.wordId, detail: shown, at: asked)
        } catch { inputError = ErrorNote.say(error) }
    }

    private func submitWrite(_ item: PracticeItem) async {
        busy = true; defer { busy = false }
        do {
            let r = try await RetAInClient.shared.practiceWrite(wordId: item.wordId, answer: answer,
                                                             hint: [nil, "meaning", "note"][min(hints, 2)],
                                                             seconds: Date().timeIntervalSince(appearedAt))
            writeResult = r; inputError = nil; shown = index(item); took(r.points)
            let a = PracticeItem.Attempt(correct: nil, verdict: r.verdict, reason: r.reason, fix: r.fix, answer: answer)
            update(item.wordId) { if r.kind == "meaning" { $0.attempts.meaning = a } else { $0.attempts.write = a } }
        } catch APIError.http(422, let message) { inputError = message }   // empty, not English, or explained after a hint
        catch { inputError = ErrorNote.say(error) }
    }

    /// The next hint (D78): the meaning, then the note. Logged like the other exercises' hints (D74).
    private func showHint(_ item: PracticeItem) {
        withAnimation(Motion.quick(reduceMotion)) { hints += 1 }   // the hint unfolds (D88)
        EventQueue.shared.hinted(exercise: "write", wordId: item.wordId, detail: hints == 1 ? "meaning" : "note",
                                 at: EventQueue.now())
    }

    /// Today's practice: the next in the cycle, or a pause. One exercise (D98): its next word; at the end of a round
    /// with more to come, the checkpoint; when it has nothing left, back to the tab (the reminder offered the first time).
    private func advance() {
        withAnimation(Motion.move(reduceMotion)) {   // the next card slides in like a page (D88)
            fillResult = nil; writeResult = nil; hints = 0; answer = ""; inputError = nil; shown = nil; misses = 0; wrongOpen = false
            if route == .session { sessionKind = nil; sessionStep(); return }
            guard let exercise, let set, exercise.next(set.items, day: set.day) == nil else { return }
            if exercise.more(set) > 0 { return }   // the checkpoint shows
            route = nil
            offerReminder()
        }
    }

    private func offerReminder() {
        if !PracticeReminder.asked { PracticeReminder.asked = true; askReminder = true }
    }

    /// Into one exercise (D98); with nothing ready, its next round is claimed first.
    private func start(_ kind: PracticeExercise) async {
        inputError = nil
        if let set, kind.next(set.items, day: set.day) == nil, kind.more(set) > 0 {
            guard await nextRound(kind) else { return }
        }
        route = .one(kind)
    }

    /// Into today's practice (D85): towards the goal, or, once it's reached, one Keep-going cycle of 3.
    private func startSession() {
        guard let set else { return }
        let s = DailySession(practice: set)
        inputError = nil; stop = nil; sessionKind = nil; dry = []
        extraUntil = s.reached ? s.answered + DailySession.cycle.count : nil
        route = .session
        sessionStep()
    }

    private func keepGoing() {
        guard let set else { return }
        stop = nil; extraUntil = DailySession(practice: set).answered + DailySession.cycle.count
        sessionStep()
    }

    /// The session's next move (D85): pause at the goal or the end of a Keep-going cycle; otherwise the next exercise
    /// in the cycle that has a word, claiming its next round when its claimed words are used up (D79). An exercise
    /// with nothing left today is skipped; none left at all → "That's everything for today".
    private func sessionStep() {
        guard let set else { return }
        let s = DailySession(practice: set)
        inputError = nil
        if extraUntil == nil, s.reached { stop = .goal; offerReminder(); return }
        if let e = extraUntil, s.answered >= e { stop = .extra; return }
        for k in s.order where !dry.contains(k) {
            if k.next(set.items, day: set.day) != nil { sessionKind = k; return }
            if k.more(set) > 0 { Task { await claim(k) }; return }
        }
        stop = .empty
    }

    private func claim(_ k: PracticeExercise) async {
        guard await nextRound(k), let set else { return }   // on failure the error shows with Try again
        if k.next(set.items, day: set.day) == nil { dry.insert(k) }   // the round brought nothing: don't ask again
        sessionStep()
    }

    @discardableResult private func nextRound(_ kind: PracticeExercise) async -> Bool {
        preparing = true; defer { preparing = false }
        do { set = try await RetAInClient.shared.practiceRound(exercise: kind.rawValue); inputError = nil; return true }
        catch { inputError = ErrorNote.say(error); return false }
    }

    private func leave() { route = nil }   // pops the session or the exercise; reset() follows

    /// What an exercise leaves behind, cleared however the user goes back (button, edge swipe, end of the list).
    private func reset() {
        typing = false; fillResult = nil; writeResult = nil; hints = 0; answer = ""; inputError = nil; wrongOpen = false
        shown = nil; misses = 0
        sessionKind = nil; stop = nil; extraUntil = nil; dry = []
    }

    /// The word's full card, from the user's word list (cards aren't part of the practice set).
    private func openCard(_ item: PracticeItem) async {
        do { card = try await RetAInClient.shared.words().first { $0.id == item.wordId }; inputError = nil }
        catch { inputError = ErrorNote.say(error) }
    }

    /// Mark as retained or Delete from the card: as on the Words tab; a deleted word leaves today's set (D62).
    private func cardStatus(_ w: Word, _ status: String) async {
        card = nil
        if status == "deleted" {
            guard (try? await RetAInClient.shared.deleteWord(w.id)) != nil else { return }
            advance(); await load()
        } else if (try? await RetAInClient.shared.setWordStatus(w.id, status)) != nil {
            update(w.id) { $0.status = status }
        }
    }

    private func index(_ item: PracticeItem) -> Int? { set?.items.firstIndex { $0.wordId == item.wordId } }

    private func update(_ wordId: Int, _ change: (inout PracticeItem) -> Void) {
        guard let i = set?.items.firstIndex(where: { $0.wordId == wordId }) else { return }
        change(&set!.items[i])
    }
}

/// Today's shuffle's cue (D100; the founder's frame, 2026-12-14): an ink-blue disc with an arrow, inside a ring that
/// fills with highlighter as today's 15 get done. The arrow nudges right twice when the card appears, to invite the tap;
/// still under Reduce Motion. A spinner while the session is being prepared.
private struct RingDisc: View {
    let progress: Double
    let busy: Bool
    @State private var nudge = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        ZStack {
            Circle().stroke(Color.track, lineWidth: 4).padding(3)
            Circle().trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(Color.highlighter, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90)).padding(3)
                .animation(Motion.move(reduce), value: progress)
            Circle().fill(Color.brand).padding(10)
            if busy { ProgressView().tint(.white) }
            else { Image(systemName: "arrow.right").font(.body.weight(.bold)).foregroundStyle(.white).offset(x: nudge ? 5 : 0) }
        }
        .frame(width: 64, height: 64)
        .accessibilityHidden(true)
        .task {
            guard !reduce else { return }
            try? await Task.sleep(for: .seconds(0.8))
            for _ in 0..<2 {
                withAnimation(.easeOut(duration: 0.18)) { nudge = true }
                try? await Task.sleep(for: .seconds(0.18))
                withAnimation(.spring(duration: 0.3, bounce: 0.4)) { nudge = false }
                try? await Task.sleep(for: .seconds(0.3))
            }
        }
    }
}

/// The disc once today's goal is reached: the ring closed, a highlighter seal with a check.
private struct DoneSeal: View {
    var body: some View {
        ZStack {
            Circle().stroke(Color.highlighter, lineWidth: 4).padding(3)
            Circle().fill(Color.highlighter).padding(10)
            Image(systemName: "checkmark").font(.title3.weight(.bold)).foregroundStyle(Color.onHighlighter)
        }
        .frame(width: 64, height: 64)
        .accessibilityHidden(true)
    }
}

/// Today's XP on the shuffle card: the number in New York, "XP" small beside it.
private struct TodayXP: View {
    let xp: Int
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text("\(xp)").font(.system(.title3, design: .serif).bold()).foregroundStyle(Color.ink)
                .contentTransition(.numericText(value: Double(xp)))   // the total rolls (D88)
                .animation(Motion.move(reduce), value: xp)
            Text("XP").font(.caption.weight(.semibold)).foregroundStyle(Color.inkSoft)
        }
    }
}

extension Points {
    /// Today is the best day (the server picks the earliest of equal days, so a tie is not one) and has XP.
    static func isNewBest(_ p: Points?) -> Bool { p.map { $0.best?.day == $0.day && $0.today > 0 } ?? false }
}

/// The exercises' score (founder's Figma pick, 2026-12-14): today's XP and the best-day medal, as on the shuffle card,
/// smaller. After an answer, what it added ("+12") rises in beside it and fades (D88, as the chip's did). A new best
/// day: the medal carries today's number, tagged, and the XP number drops, as on the card.
private struct ExerciseScore: View {
    let points: Points?
    let gained: Int?

    var body: some View {
        let xp = points?.today ?? 0
        let newBest = Points.isNewBest(points)
        HStack(spacing: 10) {
            if let gained {
                Text("+\(gained)").font(.subheadline.weight(.semibold)).foregroundStyle(Color.brandText)
                    .transition(.asymmetric(insertion: .offset(y: 8).combined(with: .opacity),
                                            removal: .offset(y: -6).combined(with: .opacity)))
            }
            if !newBest { TodayXP(xp: xp) }
            if let best = points?.best { RecordMedal(xp: newBest ? xp : best.xp, isNew: newBest, scale: 0.82) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(points.map { p in newBest ? "\(p.today) XP today, a new best day"
                                         : "\(p.today) XP today" + (p.best.map { ", best day \($0.xp)" } ?? "") } ?? "XP")
        .accessibilityHint("Opens Profile")
    }
}

/// The best day's XP as a medal (D76): a white disc on two highlighter ribbons. On a new best day it carries today's
/// number, with a sparkle and a "new best" tag beside it.
private struct RecordMedal: View {
    let xp: Int
    let isNew: Bool
    var scale: CGFloat = 1   // the exercises' score row draws it smaller

    var body: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .top) {
                Ribbons().fill(Color.highlighter)
                Ribbons().stroke(Color.ink, style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
                Circle().fill(Color.card).overlay(Circle().stroke(Color.ink, lineWidth: 2))
                    .frame(width: 31, height: 31).padding(.top, 1.5)
                Text("\(xp)").font(.caption.bold()).monospacedDigit().foregroundStyle(Color.ink)
                    .minimumScaleFactor(0.7).lineLimit(1).frame(width: 26).padding(.top, 9)
            }
            .frame(width: 34, height: 44)
            .scaleEffect(scale).frame(width: 34 * scale, height: 44 * scale)
            if isNew {
                Text("new best").font(.caption.weight(.semibold)).foregroundStyle(Color.onHighlighter)
                    .padding(.horizontal, 6).padding(.vertical, 1)
                    .background(Color.highlighter, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .overlay(alignment: .topLeading) {
            if isNew { Sparkle().fill(Color.ink).frame(width: 12, height: 12).offset(x: 34 * scale + 2) }
        }
    }

    /// The medal's two ribbon tails, in the 34 × 44 box.
    private struct Ribbons: Shape {
        func path(in r: CGRect) -> Path {
            Path { p in
                for side in [false, true] {
                    let pts: [CGPoint] = [.init(x: 10, y: 26), .init(x: 6, y: 42), .init(x: 11.5, y: 38.5), .init(x: 15.5, y: 43), .init(x: 18, y: 30)]
                    let m = pts.map { side ? CGPoint(x: 34 - $0.x, y: $0.y) : $0 }
                    p.move(to: m[0]); m.dropFirst().forEach { p.addLine(to: $0) }; p.closeSubpath()
                }
            }
        }
    }
}

/// A four-point sparkle, as in the illustrations.
private struct Sparkle: Shape {
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY), w = r.width / 2, k = r.width / 8
        return Path { p in
            p.move(to: .init(x: c.x, y: c.y - w))
            p.addLine(to: .init(x: c.x + k, y: c.y - k)); p.addLine(to: .init(x: c.x + w, y: c.y))
            p.addLine(to: .init(x: c.x + k, y: c.y + k)); p.addLine(to: .init(x: c.x, y: c.y + w))
            p.addLine(to: .init(x: c.x - k, y: c.y + k)); p.addLine(to: .init(x: c.x - w, y: c.y))
            p.addLine(to: .init(x: c.x - k, y: c.y - k)); p.closeSubpath()
        }
    }
}

/// The user's own note on a word (D59) in practice: a note card, the one place with ruled lines (D70).
struct YourNote: View {
    let note: String
    /// Given: the note's blanks ("_____", from `hidingWord`) drawn as the dusty letter cells, this many (2026-12-15).
    var letters: Int? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("your note").font(.caption.weight(.semibold)).foregroundStyle(Color.inkSoft)
            let font = Font.system(.title3, design: .serif).italic()
            Group {
                if let letters, note.contains("_____") {
                    FillSentence(text: note, letters: letters, gap: .blank, font: font)
                } else {
                    Text(note).font(font)
                }
            }
            .foregroundStyle(Color.brandText)
        }
        .noteCard()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("practice-note")
    }

    /// The user's note with the word and its forms blanked (a note often holds the word itself): any token
    /// starting with the first 6 letters of a word in the entry ("adversity" → also "adverse", "Adversities").
    static func hidingWord(_ note: String, word: String) -> String {
        word.lowercased().split(whereSeparator: { !$0.isLetter }).filter { $0.count >= 2 }
            .reduce(note) { text, part in
                let stem = NSRegularExpression.escapedPattern(for: String(part.prefix(6)))
                return text.replacingOccurrences(of: "\\b\(stem)\\w*", with: "_____",
                                                 options: [.regularExpression, .caseInsensitive])
            }
    }
}

/// A labelled row inside an exercise card (the fill-in's meaning and note, retain-031 "B", 2026-12-17): a small
/// uppercase label, as "Or pick one" on the Practice tab, over its content.
struct CardRow<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased()).font(.caption.bold()).kerning(0.4).foregroundStyle(.secondary)
            content.fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// An exercise's name over its card (D100; the fill-in sketch): its drawing small, then the name. Shown in the
/// session only; one exercise alone has its name as the screen's title (2026-12-14).
struct ExerciseLabel: View {
    let kind: PracticeExercise
    @Environment(\.exerciseLabelShown) private var shown

    var body: some View {
        if shown { label }
    }

    private var label: some View {
        HStack(spacing: 8) {
            Image(kind.illustration).resizable().scaledToFit().frame(width: 46, height: 32).accessibilityHidden(true)
            Text(kind.title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.inkSoft)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("exercise-header-\(kind.rawValue)")
        }
    }
}

/// An answer's verdict (D100; the fill-in sketch): a filled disc with its mark, then the title in New York. Right is
/// highlighter yellow, nearly orange, wrong red.
struct VerdictTitle: View {
    enum Tone { case right, nearly, wrong }
    let title: String
    let tone: Tone
    @ScaledMetric(relativeTo: .title3) private var disc: CGFloat = 28   // grows with the text

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: tone == .right ? "checkmark" : tone == .nearly ? "exclamationmark" : "xmark")
                .font(.footnote.weight(.heavy))
                .foregroundStyle(tone == .right ? Color.onHighlighter : Color.white)
                .frame(width: disc, height: disc)
                .background(tone == .right ? Color.highlighter : tone == .nearly ? Color.orange : Color.red, in: Circle())
                .alignmentGuide(.firstTextBaseline) { [disc] in $0[VerticalAlignment.center] + disc * 0.22 }   // centred on the capitals
                .accessibilityHidden(true)
            Text(title).font(.system(.title3, design: .serif).bold()).foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)   // wraps, never "…"
        }
    }
}

private struct ExerciseLabelShownKey: EnvironmentKey { static let defaultValue = true }
extension EnvironmentValues {
    /// Whether an exercise shows its small name over its card (the session) or not (one exercise alone).
    var exerciseLabelShown: Bool {
        get { self[ExerciseLabelShownKey.self] }
        set { self[ExerciseLabelShownKey.self] = newValue }
    }
}
