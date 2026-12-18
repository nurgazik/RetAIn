import SwiftUI

/// The daily streak greeting (D104): on the first open of each day (the server's day, which starts at 4 am, D51) the
/// app greets the reader with the streak and a month calendar. A day counts when they practise or read (D74), never
/// for opening the app, so the line under the flame says what today still needs. Skipped while nothing has ever
/// counted (a new user meets it the morning after their first practice). Figma: retain-035, the founder's copy.
struct StreakGreetingView: View {
    let stats: UserStats
    let done: () -> Void
    @State private var month: String   // "yyyy-MM-01" of the month on show

    init(stats: UserStats, done: @escaping () -> Void) {
        self.stats = stats; self.done = done
        _month = State(initialValue: StreakDays.monthStart(stats.day))
    }

    private var lit: Bool { stats.streak.current > 0 }
    private var message: String {
        if stats.streak.todayCounts {   // read from Safari before opening; or practised before 4 am without leaving the app
            return (stats.today?.piecesRead ?? 0) > 0 ? "You read today, so your streak continues."
                : "You practised today, so your streak continues."
        }
        return lit ? "Practise to make it \(stats.streak.current + 1)." : "Start a new streak today."
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text(StreakDays.longDate(stats.day)).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    .padding(.top, 24)
                BigFlame(number: stats.streak.current, lit: lit).padding(.top, 12)
                Text("day streak").font(.system(.title2, design: .serif).weight(.semibold)).foregroundStyle(Color.ink)
                Text(message).font(.callout).foregroundStyle(Color.inkSoft).multilineTextAlignment(.center)
                    .padding(.top, 6).accessibilityIdentifier("streak-message")
                StreakCalendar(stats: stats, month: $month).padding(.top, 20)
            }
            .padding(.horizontal, 16).padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            Button("Let's go", action: done).buttonStyle(FlatButtonStyle())
                .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 8).background(Color.paper)
                .accessibilityIdentifier("streak-go")
        }
        .background(Color.paper.ignoresSafeArea())
        .accessibilityElement(children: .contain).accessibilityIdentifier("streak-greeting")
    }
}

/// The flame with the streak number on it: yellow when the streak is alive, an empty dashed outline at 0.
private struct BigFlame: View {
    let number: Int
    let lit: Bool
    var body: some View {
        ZStack {
            Circle().fill(lit ? Color.blobPeach : Color.track).frame(width: 128, height: 128).offset(y: 21)
            if lit {
                FlameShape().fill(Color.highlighter).frame(width: 120, height: 150)
                FlameShape(inner: true).fill(Color.white.opacity(0.55)).frame(width: 120, height: 150)
                FlameShape().stroke(Color.ink, style: StrokeStyle(lineWidth: 2.6, lineJoin: .round)).frame(width: 120, height: 150)
            } else {
                FlameShape().fill(Color.card).frame(width: 120, height: 150)
                FlameShape().stroke(Color.inkSoft, style: StrokeStyle(lineWidth: 2.2, lineJoin: .round, dash: [6, 5]))
                    .frame(width: 120, height: 150)
            }
            Text("\(number)").font(.system(size: 52, weight: .bold, design: .serif))
                .foregroundStyle(lit ? Color.onHighlighter : Color.inkSoft)
                .lineLimit(1).minimumScaleFactor(0.5).frame(width: 72).offset(y: 36)
                .accessibilityIdentifier("streak-number")
        }
        .frame(width: 150, height: 160)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(number) day streak")
    }
}

/// A small flame that reads as one on a yellow day (retain-036 B): coral body, ink outline, a yellow lick of light,
/// and a rim in the card's colour to lift it off the day.
private struct FlameBadge: View {
    let width: CGFloat
    var body: some View {
        let w = width * 120 / 140, h = w * 1.25
        ZStack {
            FlameShape().stroke(Color.card, style: StrokeStyle(lineWidth: width * 0.16, lineJoin: .round))
            FlameShape().fill(Color.seams[2])   // the coral
            FlameShape().stroke(Color.ink, style: StrokeStyle(lineWidth: max(0.8, width * 0.064), lineJoin: .round))
            FlameShape(inner: true).fill(Color.highlighter)
        }
        .frame(width: w, height: h)
        .frame(width: width, height: width * 1.25)
        .accessibilityHidden(true)
    }
}

/// The flame drawing (retain-035), in a 120 × 150 box; `inner` is the pale lick of light inside it.
struct FlameShape: Shape {
    var inner = false
    func path(in r: CGRect) -> Path {
        let sx = r.width / 120, sy = r.height / 150
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * sx, y: r.minY + y * sy) }
        var path = Path()
        if inner {
            path.move(to: p(60, 70))
            path.addCurve(to: p(80, 114), control1: p(64, 86), control2: p(80, 96))
            path.addCurve(to: p(60, 136), control1: p(80, 128), control2: p(71, 136))
            path.addCurve(to: p(40, 114), control1: p(49, 136), control2: p(40, 128))
            path.addCurve(to: p(60, 70), control1: p(40, 100), control2: p(52, 92))
        } else {
            path.move(to: p(60, 6))
            path.addCurve(to: p(100, 94), control1: p(66, 34), control2: p(100, 52))
            path.addCurve(to: p(60, 144), control1: p(100, 124), control2: p(82, 144))
            path.addCurve(to: p(20, 94), control1: p(38, 144), control2: p(20, 124))
            path.addCurve(to: p(40, 40), control1: p(20, 70), control2: p(34, 58))
            path.addCurve(to: p(54, 62), control1: p(46, 56), control2: p(52, 60))
            path.addCurve(to: p(60, 6), control1: p(52, 40), control2: p(54, 22))
        }
        path.closeSubpath()
        return path
    }
}

/// The month: the current streak's days yellow, joined by a band, a flame on each one's corner; other days that counted
/// plain yellow, missed days grey, today a dashed circle, the days ahead empty circles; days before the first day that
/// ever counted are bare numbers (not "missed"). The arrows browse from that first month to this one.
private struct StreakCalendar: View {
    let stats: UserStats
    @Binding var month: String

    enum Kind: String { case streak, practised, missed, today, future, before }

    private var counted: Set<String> { Set(stats.activeDays ?? []) }
    private var first: String { (stats.activeDays ?? []).first ?? stats.day }
    private var streakRange: ClosedRange<String>? {
        guard stats.streak.current > 0 else { return nil }
        let end = stats.streak.todayCounts ? stats.day : StreakDays.add(-1, to: stats.day)
        return StreakDays.add(-(stats.streak.current - 1), to: end)...end
    }

    func kind(_ d: String) -> Kind {
        if d > stats.day { return .future }
        if let r = streakRange, r.contains(d) { return .streak }
        if d == stats.day { return .today }
        if counted.contains(d) { return .practised }
        return d < first ? .before : .missed
    }

    var body: some View {
        let canBack = month > StreakDays.monthStart(first)
        let canForward = month < StreakDays.monthStart(stats.day)
        VStack(spacing: 8) {
            HStack {
                arrow("chevron.left", "streak-prev", enabled: canBack) { month = StreakDays.addMonths(-1, to: month) }
                Spacer()
                Text(StreakDays.monthTitle(month)).font(.system(.title3, design: .serif).weight(.semibold))
                    .foregroundStyle(Color.ink).accessibilityIdentifier("streak-month")
                Spacer()
                arrow("chevron.right", "streak-next", enabled: canForward) { month = StreakDays.addMonths(1, to: month) }
            }
            HStack(spacing: 0) {
                ForEach(Array(StreakDays.weekdayLetters.enumerated()), id: \.offset) { _, l in
                    Text(l).font(.caption.weight(.semibold)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            let cells = StreakDays.grid(month)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 8) {
                ForEach(Array(cells.enumerated()), id: \.offset) { i, d in
                    if let d { cell(d, column: i % 7, last: i % 7 == 6) } else { Color.clear.frame(height: 36) }
                }
            }
            HStack(spacing: 14) {
                legend(.streak, "streak"); legend(.practised, "practised"); legend(.missed, "missed"); legend(.today, "today")
            }
            .padding(.top, 4).accessibilityHidden(true)
        }
        .padding(.horizontal, 17).padding(.top, 14).padding(.bottom, 16)
        .paperCard()
    }

    private func arrow(_ symbol: String, _ id: String, enabled: Bool, _ go: @escaping () -> Void) -> some View {
        Button(action: go) {
            Image(systemName: symbol).font(.body.weight(.semibold)).frame(width: 32, height: 32).contentShape(Rectangle())
        }
        .foregroundStyle(Color.brandText).disabled(!enabled).opacity(enabled ? 1 : 0.25)
        .accessibilityLabel(symbol == "chevron.left" ? "Previous month" : "Next month").accessibilityIdentifier(id)
    }

    private func cell(_ d: String, column: Int, last: Bool) -> some View {
        let k = kind(d)
        let joinLeft = k == .streak && column > 0 && kind(StreakDays.add(-1, to: d)) == .streak
            && StreakDays.monthStart(StreakDays.add(-1, to: d)) == month
        let joinRight = k == .streak && !last && kind(StreakDays.add(1, to: d)) == .streak
            && StreakDays.monthStart(StreakDays.add(1, to: d)) == month
        let number = Int(d.suffix(2)) ?? 0
        return ZStack {
            HStack(spacing: 0) {   // the band joining the streak's days
                Color.highlighter.opacity(joinLeft ? 0.4 : 0)
                Color.highlighter.opacity(joinRight ? 0.4 : 0)
            }
            .frame(height: 36)
            dot(k)
                .overlay(alignment: .topTrailing) {   // the date stays centred; a flame on the day's corner (retain-036 B)
                    if k == .streak { FlameBadge(width: 14).offset(x: 6, y: -8) }
                }
            Text("\(number)")
                .font(k == .streak || k == .today ? .subheadline.weight(.semibold) : .callout)
                .foregroundStyle(k == .streak || k == .practised ? Color.onHighlighter : k == .today ? Color.ink : Color.inkSoft)
                .opacity(k == .before ? 0.5 : 1)
        }
        .frame(height: 36)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(number)")
        .accessibilityValue(k.rawValue)
        .accessibilityIdentifier("streak-day-" + d)
    }

    @ViewBuilder private func dot(_ k: Kind, size: CGFloat = 36) -> some View {
        switch k {
        case .streak, .practised: Circle().fill(Color.highlighter).frame(width: size, height: size)
        case .missed: Circle().fill(Color.track).frame(width: size, height: size)
        case .today: Circle().strokeBorder(Color.ink, style: StrokeStyle(lineWidth: size > 20 ? 1.5 : 1, dash: size > 20 ? [4, 3] : [2, 2]))
                .frame(width: size, height: size)
        case .future: Circle().strokeBorder(Color.hairline, lineWidth: 1).frame(width: size, height: size)
        case .before: Color.clear.frame(width: size, height: size)
        }
    }

    private func legend(_ k: Kind, _ label: String) -> some View {
        HStack(spacing: 5) {
            dot(k, size: 10)
            if k == .streak { FlameBadge(width: 11) }
            Text(label).font(.caption).foregroundStyle(Color.inkSoft)
        }
    }
}

/// Day arithmetic on the server's "yyyy-MM-dd" days, in UTC so no time zone or clock change moves a day.
enum StreakDays {
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = Calendar.current.firstWeekday   // Monday or Sunday first, as the phone's region has it
        c.locale = Locale.current
        return c
    }()
    private static let iso: DateFormatter = {
        let f = DateFormatter(); f.calendar = calendar; f.timeZone = calendar.timeZone
        f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"; return f
    }()
    private static func formatter(_ template: String) -> DateFormatter {
        let f = DateFormatter(); f.calendar = calendar; f.timeZone = calendar.timeZone; f.locale = .current
        f.setLocalizedDateFormatFromTemplate(template); return f
    }
    private static let long = formatter("EEEEdMMMM")
    private static let title = formatter("LLLLyyyy")

    static func date(_ s: String) -> Date { iso.date(from: s) ?? Date() }
    static func string(_ d: Date) -> String { iso.string(from: d) }
    static func add(_ n: Int, to s: String) -> String { string(calendar.date(byAdding: .day, value: n, to: date(s))!) }
    static func addMonths(_ n: Int, to s: String) -> String { string(calendar.date(byAdding: .month, value: n, to: date(s))!) }
    static func monthStart(_ s: String) -> String { String(s.prefix(8)) + "01" }
    static func longDate(_ s: String) -> String { long.string(from: date(s)) }
    static func monthTitle(_ s: String) -> String { title.string(from: date(s)) }
    static var weekdayLetters: [String] {
        let l = calendar.veryShortStandaloneWeekdaySymbols, f = calendar.firstWeekday - 1
        return Array(l[f...] + l[..<f])
    }
    /// The month's days in week rows, nil for the blanks before the 1st.
    static func grid(_ month: String) -> [String?] {
        let start = date(month)
        let lead = (calendar.component(.weekday, from: start) - calendar.firstWeekday + 7) % 7
        let count = calendar.range(of: .day, in: .month, for: start)!.count
        return Array(repeating: nil, count: lead) + (0..<count).map { add($0, to: month) }
    }
}

/// When to greet: once per server day, and only after something has ever counted. The simulator (tests and checks)
/// never greets unless launched with `-streakGreeting`; `-streakDemo normal|one|lost|counted` shows made-up stats.
enum StreakGreetingGate {
    private static let key = "streakGreetedDay"
    private static var shownThisLaunch = false

    static func greeting() async -> UserStats? {
        if let demo = demo() { return take(demo) }
        #if targetEnvironment(simulator)
        guard CommandLine.arguments.contains("-streakGreeting") else { return nil }
        #endif
        guard let s = try? await RetAInClient.shared.stats(), !(s.activeDays ?? []).isEmpty else { return nil }
        #if targetEnvironment(simulator)
        return take(s)
        #else
        guard SessionStore.defaults.string(forKey: key) != s.day else { return nil }
        SessionStore.defaults.set(s.day, forKey: key)
        return s
        #endif
    }

    private static func take(_ s: UserStats) -> UserStats? {
        guard !shownThisLaunch else { return nil }
        shownThisLaunch = true
        return s
    }

    private static func demo() -> UserStats? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-streakDemo"), i + 1 < args.count else { return nil }
        let today = StreakDays.string(StreakDays.calendar.date(from: Calendar.current.dateComponents([.year, .month, .day], from: Date()))!)
        func ago(_ r: [Int]) -> [String] { r.map { StreakDays.add(-$0, to: today) } }
        let (days, current, counts): ([String], Int, Bool) = switch args[i + 1] {
        case "one": (ago([1] + Array(3...12) + [15, 16, 18]), 1, false)
        case "lost": (ago(Array(2...12) + [15, 16, 18]), 0, false)
        case "counted": (ago(Array(0...12) + [15, 16, 18]), 13, true)
        default: (ago(Array(1...12) + [15, 16, 18]), 12, false)
        }
        let sorted = days.sorted()
        return UserStats(day: today, streak: .init(current: current, best: max(current, 12), todayCounts: counts,
                                                   totalDays: sorted.count), activeDays: sorted,
                         today: .init(answers: 0, piecesRead: counts ? 1 : 0))
    }
}
