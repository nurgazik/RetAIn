import SwiftUI

/// The fourth tab (D76): your numbers (XP and the streak, both worked out by the server) and Settings inside it.
/// Leaderboards (weekly and all-time) join here once other people use the app.
struct ProfileView: View {
    @State private var points: Points?
    @State private var stats: UserStats?

    var body: some View {
        NavigationStack {
            ScrollView {   // D100: a card per number family, each with its drawing; the same numbers as before
                VStack(spacing: 16) {
                    statCard(image: "illo-xp", value: points.map { "\($0.today) XP" } ?? "– XP", caption: "Today", columns: [
                        .init(value: points.map { "\(max($0.best?.xp ?? 0, $0.today))" } ?? "–", label: "Best day",
                              note: points.flatMap(Self.bestDay)),
                        .init(value: points.map { "\($0.week)" } ?? "–", label: "This week"),
                        .init(value: points.map { "\($0.total)" } ?? "–", label: "All time"),
                    ])
                    statCard(image: "illo-streak", value: stats.map { Self.days($0.streak.current) } ?? "–",
                             caption: "Current streak", columns: [
                        .init(value: stats.map { Self.days($0.streak.best) } ?? "–", label: "Longest"),
                        .init(value: stats.map { "\($0.streak.totalDays)" } ?? "–", label: "Days practised"),
                    ])
                    NavigationLink { SettingsView() } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "gearshape").foregroundStyle(Color.brandText).accessibilityHidden(true)
                            Text("Settings").foregroundStyle(Color.ink)
                            Spacer()
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color.inkFaint)
                                .accessibilityHidden(true)
                        }
                        .padding(.horizontal, 18).padding(.vertical, 16)
                        .paperCard(radius: 18)
                        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(CardPressStyle())   // one button, read as "Settings"
                }
                .padding()
            }
            .background(Color.paper.ignoresSafeArea())
            .navigationTitle("Profile")
            .task { await load() }          // each time the tab appears: practice elsewhere changes the numbers
            .refreshable { await load() }
        }
    }

    /// A number family on a card: its drawing, the headline number in New York, then the rest in columns (as on the
    /// end screen): number, label, and an optional third line (the best day's date).
    private func statCard(image: String, value: String, caption: String, columns: [StatColumns.Column]) -> some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                Image(image).resizable().scaledToFit().frame(width: 96, height: 68).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(value).font(.system(.title, design: .serif).bold()).foregroundStyle(Color.ink)
                        .contentTransition(.numericText())
                    Text(caption).font(.subheadline).foregroundStyle(Color.inkSoft)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Rectangle().fill(Color.hairline).frame(height: 1)
            StatColumns(columns: columns)
        }
        .padding(18)
        .paperCard()
    }

    private func load() async {
        async let p = try? RetAInClient.shared.points()
        async let s = try? RetAInClient.shared.stats()
        let (np, ns) = await (p, s)
        if let np { points = np }
        if let ns { stats = ns }
    }

    static func days(_ n: Int) -> String { n == 1 ? "1 day" : "\(n) days" }

    /// The best day's date under its number on the XP card: "Nov 8", or "today".
    static func bestDay(_ p: Points) -> String? {
        let full = best(p)
        guard let dot = full.range(of: " · ") else { return nil }
        return String(full[dot.upperBound...])
    }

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
