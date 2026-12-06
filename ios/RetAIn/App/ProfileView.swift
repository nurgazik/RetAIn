import SwiftUI

/// The fourth tab (D76): your numbers (XP and the streak, both worked out by the server) and Settings inside it.
/// Leaderboards (weekly and all-time) join here once other people use the app.
struct ProfileView: View {
    @State private var points: Points?
    @State private var stats: UserStats?

    var body: some View {
        NavigationStack {
            Form {
                Section("XP") {
                    LabeledContent("Today", value: points.map { "\($0.today)" } ?? "–")
                    LabeledContent("Best day", value: points.map(Self.best) ?? "–")
                    LabeledContent("This week", value: points.map { "\($0.week)" } ?? "–")
                    LabeledContent("All time", value: points.map { "\($0.total)" } ?? "–")
                }
                .listRowBackground(Color.card)
                Section("Streak") {
                    LabeledContent("Current", value: stats.map { Self.days($0.streak.current) } ?? "–")
                    LabeledContent("Longest", value: stats.map { Self.days($0.streak.best) } ?? "–")
                    LabeledContent("Days practised", value: stats.map { "\($0.streak.totalDays)" } ?? "–")
                }
                .listRowBackground(Color.card)
                Section {
                    NavigationLink { SettingsView() } label: { Label("Settings", systemImage: "gearshape") }
                }
                .listRowBackground(Color.card)
            }
            .notebookList()   // D70
            .navigationTitle("Profile")
            .task { await load() }          // each time the tab appears: practice elsewhere changes the numbers
            .refreshable { await load() }
        }
    }

    private func load() async {
        async let p = try? RetAInClient.shared.points()
        async let s = try? RetAInClient.shared.stats()
        let (np, ns) = await (p, s)
        if let np { points = np }
        if let ns { stats = ns }
    }

    static func days(_ n: Int) -> String { n == 1 ? "1 day" : "\(n) days" }

    /// "210 · Nov 8"; today's date reads "today".
    static func best(_ p: Points) -> String {
        guard let b = p.best else { return "0" }
        if b.day == p.day { return "\(b.xp) · today" }
        // A day key is a calendar date, not a moment: build and print it in one fixed zone, so the phone's zone
        // can't shift it (read as UTC and printed in Pacific time, "2026-11-01" showed as Oct 31).
        let ymd = b.day.split(separator: "-").compactMap { Int($0) }
        guard ymd.count == 3, let d = Self.utc.date(from: DateComponents(year: ymd[0], month: ymd[1], day: ymd[2]))
        else { return "\(b.xp)" }
        var style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        style.timeZone = .gmt
        return "\(b.xp) · \(d.formatted(style))"
    }

    private static let utc: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = .gmt; return c }()
}

/// Practice's counter (D76): today's XP against the best day; a "+12" flashes beside it when an answer adds XP.
/// Tapping it opens Profile.
struct PointsChip: View {
    let points: Points?
    let gained: Int?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let gained {   // D88: "+N" rises in and fades; no haptic (the answer already had one)
                    Text("+\(gained)").fontWeight(.semibold).foregroundStyle(Color.brandText)
                        .transition(.asymmetric(insertion: .offset(y: 8).combined(with: .opacity),
                                                removal: .offset(y: -6).combined(with: .opacity)))
                }
                Text(label).foregroundStyle(.primary)
                    .contentTransition(.numericText(value: Double(points?.today ?? 0)))   // the total rolls
            }
            .font(.subheadline.monospacedDigit())
        }
        .accessibilityIdentifier("points-chip")
        .accessibilityLabel(points.map { "\($0.today) XP today, best day \($0.best?.xp ?? 0)" } ?? "XP")
    }

    private var label: String {
        guard let p = points else { return "– XP" }
        return "\(p.today) XP · best \(max(p.best?.xp ?? 0, p.today))"
    }
}
