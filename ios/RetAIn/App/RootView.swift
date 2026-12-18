import SwiftUI
import WidgetKit

struct RootView: View {
    @Environment(SessionState.self) private var session
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab = "practice"   // D64: no paste tab; reading happens from the other app's share sheet
    @State private var openWordId: Int?
    @State private var greeting: UserStats?   // D104: the daily streak greeting, first open of the day
    var body: some View {
        if session.signedIn {
            TabView(selection: $tab) {
                PracticeView(openProfile: { tab = "profile" }).tabItem { Label("Practice", systemImage: "pencil.and.list.clipboard") }.tag("practice")
                WordsView(openWordId: $openWordId).tabItem { Label("Words", systemImage: "character.book.closed") }.tag("words")
                ReadsView().tabItem { Label("My Reads", systemImage: "books.vertical") }.tag("reads")
                ProfileView().tabItem { Label("Profile", systemImage: "person.crop.circle") }.tag("profile")  // D76: Settings lives inside
            }
            .tint(.brandText)
            // The widget links to retain://word/<id>: open that word in the Words tab.
            .onOpenURL { url in
                guard let id = WordLink.id(from: url) else { return }
                tab = "words"; openWordId = id
            }
            // Keep the widget's word copy fresh even if the Words tab is never opened.
            .onChange(of: scenePhase, initial: true) { _, phase in
                guard phase == .active else { return }
                Task { await cacheWords() }
                Task {
                    await EventQueue.shared.flush()  // D74: anything queued offline or by an extension
                    if greeting == nil, let s = await StreakGreetingGate.greeting() { greeting = s }   // after the flush: a read from Safari counts
                }
            }
            .fullScreenCover(item: $greeting) { s in
                StreakGreetingView(stats: s) { greeting = nil; tab = "practice" }
            }
        } else {
            SignInView()
        }
    }

    private func cacheWords() async {
        guard let words = try? await RetAInClient.shared.words() else { return }
        WordsStore.replaceAll(words); WidgetCenter.shared.reloadAllTimelines()
    }
}

