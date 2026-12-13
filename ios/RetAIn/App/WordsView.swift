import SwiftUI
import WidgetKit

/// What the Words list shows and in what order (D71); both remembered between launches.
enum WordsShow: String, CaseIterable {
    case all, learning, retained
    var label: String { ["all": "All", "learning": "Retaining", "retained": "Retained"][rawValue]! }
}
enum WordsSort: String, CaseIterable {
    case az, newest, oldest
    var label: String { ["az": "A–Z", "newest": "Newest first", "oldest": "Oldest first"][rawValue]! }
}

struct WordsView: View {
    /// Set by a widget tap (retain://word/<id>): open that word's card once the list is loaded.
    @Binding var openWordId: Int?
    @State private var words: [Word] = []
    @State private var path: [Word] = []
    @State private var newWord = ""
    @State private var error: String?
    @State private var busy = false
    @State private var added = 0       // bumps on each save: the Add button shows a tick for a moment
    @State private var showTick = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var previewing: Previewed?   // D94: a word looked up in search before it's retained
    @State private var dictionary: [DictionaryHit] = []
    @State private var dictionaryFor = ""          // the query `dictionary` answers (empty: loading or none)
    @State private var query = ""      // search (App/WordSearch.swift); it looks across all words, whatever the filter
    @AppStorage("wordsShow") private var show: WordsShow = .all
    @AppStorage("wordsSort") private var sort: WordsSort = .az
    @Environment(\.scenePhase) private var scenePhase
    @State private var exploring = false   // D97: the discover deck, full screen
    @State private var loaded = false      // the first load answered: an empty list is really empty

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if searching { searchResults } else { allWords }
                if let error { Text(error).foregroundStyle(.red).font(.caption) }
            }
            .notebookList()   // D70: paper behind, cream rows; native swipe, search and refresh
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Search words, meanings, notes")
            .autocorrectionDisabled().textInputAutocapitalization(.never)
            .navigationTitle("Words")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {  // D71: one standard menu instead of controls in the list
                    Menu {
                        Section("Show") {  // buttons with a tick, so each section keeps its heading
                            ForEach(WordsShow.allCases, id: \.self) { o in
                                Button { show = o } label: { if show == o { Label(o.label, systemImage: "checkmark") } else { Text(o.label) } }
                            }
                        }
                        Section("Sort by") {
                            ForEach(WordsSort.allCases, id: \.self) { o in
                                Button { sort = o } label: { if sort == o { Label(o.label, systemImage: "checkmark") } else { Text(o.label) } }
                            }
                        }
                    } label: {  // filled while anything but the default is on, so a hidden filter isn't forgotten
                        Image(systemName: show == .all && sort == .az ? "line.3.horizontal.decrease.circle"
                                                                      : "line.3.horizontal.decrease.circle.fill")
                    }
                    .accessibilityLabel("Show and sort").accessibilityIdentifier("words-filter")
                }
            }
            .navigationDestination(item: $previewing) { p in
                WordPreview(word: p.word) { _ in }   // the list reloads on .wordsChanged
            }
            .task(id: query) { await lookUpDictionary() }
            .navigationDestination(for: Word.self) { w in
                WordCardView(word: w, surface: "words", onStatus: { status in Task { await set(w, status); path.removeAll() } },
                             onNote: { text in let saved = try await RetAInClient.shared.setNote(w.id, text); await load(); return saved })
            }
            .onChange(of: openWordId, initial: true) { _, _ in openPending() }
            .onChange(of: words) { _, _ in openPending() }
            .fullScreenCover(isPresented: $exploring) { ExploreView() }   // the list reloads on .wordsChanged
            .refreshable { await load() }
            .task { await load() }
            .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await load() } } }
            .onReceive(NotificationCenter.default.publisher(for: .wordsChanged)) { _ in Task { await load() } }   // D92
        }
    }

    private var searching: Bool { !WordSearch.fold(query).isEmpty }

    @ViewBuilder private var allWords: some View {
        Section {
            HStack {
                TextField("Add new word", text: $newWord).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .onSubmit { Task { await add(newWord) } }
                Button { Task { await add(newWord) } } label: {   // saves at once: typing a word and tapping Add is the decision
                    ZStack {
                        if showTick {
                            Image(systemName: "checkmark").fontWeight(.black)
                                .transition(reduceMotion ? .opacity : .scale(scale: 0.3).combined(with: .opacity))
                        } else {
                            Text("Add").transition(.opacity.animation(.easeOut(duration: 0.08)))   // gone before the tick lands
                        }
                    }
                }
                .disabled((newWord.trimmingCharacters(in: .whitespaces).isEmpty && !showTick) || busy)
                .buttonStyle(FlatButtonStyle(kind: showTick ? .done : .primary, height: 36)).frame(width: 76)
                .accessibilityLabel(showTick ? "Added" : "Add")
                .sensoryFeedback(.gotIt, trigger: added)
            }
            .listRowBackground(Color.card)
        }
        Section {   // D97, D100: a card of its own with its drawing, like Practice's
            Button { exploring = true } label: {
                IllustratedRow(image: "illo-explore", title: "Explore words", subtitle: "New words to retain, one card at a time")
                    .padding(.vertical, 6)
            }
            .buttonStyle(CardPressStyle())
            .listRowBackground(Color.card)
            .accessibilityIdentifier("explore-words")
        }
        if loaded, words.isEmpty {   // D100: a new reader's first screen here
            IllustratedMessage(image: "illo-notebook", title: "Your words live here",
                               message: "Add a word above, or share one to RetAIn from any app.", maxHeight: 120)
                .padding(.vertical, 12)
                .listRowBackground(Color.clear)
        }
        if groups.isEmpty, !words.isEmpty {
            Text(show == .retained ? "No retained words yet." : "No words here.").foregroundStyle(Color.inkSoft)
                .listRowBackground(Color.card)
        }
        ForEach(groups, id: \.0) { status, list in
            Section("\(Word.statusLabel(status)) · \(list.count)") {
                ForEach(list) { w in row(w, nil) }
            }
            .listRowBackground(Color.card)
        }
    }

    /// Ranked hits (exact, starts with, a form of it, contains, your note, a meaning, a near-miss spelling);
    /// then, unless the query is a word you already have (or a form of one), the dictionary (D94).
    @ViewBuilder private var searchResults: some View {
        let hits = WordSearch.results(words, query)
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !hits.isEmpty {  // yours first: a misspelling shouldn't sit above the word it probably means
            Section("\(hits.count) result\(hits.count == 1 ? "" : "s")") {
                ForEach(hits) { h in row(h.word, h) }
            }
            .listRowBackground(Color.card)
        }
        if Self.offersDictionary(words, typed, hits) { dictionarySection(typed) }
    }

    /// The dictionary shows unless the query names a word you have, exactly or in its dictionary form (the
    /// server would fold "bolstered" into "bolster" anyway, D58).
    static func offersDictionary(_ words: [Word], _ typed: String, _ hits: [WordSearch.Hit]) -> Bool {
        WordSearch.fold(typed).count >= 2 && !WordSearch.hasExact(words, typed) && !hits.contains(where: { $0.tier == 2 })
    }

    /// D94: words to look up before retaining; a tap opens the preview. Nothing found: the typed word itself,
    /// so a word the dictionary lacks can still be retained from its preview.
    @ViewBuilder private func dictionarySection(_ typed: String) -> some View {
        Section("From the dictionary") {
            if dictionaryFor != WordSearch.fold(query) {
                ProgressView().frame(maxWidth: .infinity)
            } else if dictionary.isEmpty {
                Button { preview(typed) } label: { Label("Look up “\(typed.lowercased())”", systemImage: "magnifyingglass") }
                    .accessibilityIdentifier("search-add")
            } else {
                ForEach(dictionary, id: \.headword) { h in
                    Button { preview(h.headword) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(h.headword).font(.system(.body, design: .serif).weight(.semibold)).foregroundStyle(Color.ink)
                                if let r = h.rarity { RarityIcon(band: r.band, scale: 0.6).accessibilityLabel(r.label) }
                                if h.saved { Text("retaining").font(.caption2).foregroundStyle(.secondary) }
                                Spacer()
                                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
                            }
                            Text(h.gloss).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                        }
                    }
                    .accessibilityIdentifier("dictionary-\(h.headword)")
                }
            }
        }
        .listRowBackground(Color.card)
    }

    private func preview(_ text: String) {
        let w = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !w.isEmpty { previewing = Previewed(word: w) }
    }

    private func add(_ text: String) async {
        let w = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !w.isEmpty else { return }
        busy = true; defer { busy = false }
        do {
            _ = try await RetAInClient.shared.addWord(w); newWord = ""
            confirmAdded(w)
            await load()
        } catch { self.error = error.localizedDescription }
    }

    /// The Add button turns green with a tick that pops in (a fade under Reduce Motion), then back to "Add".
    private func confirmAdded(_ w: String) {
        added += 1
        let mine = added
        withAnimation(reduceMotion ? Motion.fade : Motion.celebrate) { showTick = true }
        AccessibilityNotification.Announcement("Added \(w)").post()
        Task {
            try? await Task.sleep(for: .seconds(1.2))
            guard mine == added else { return }   // another word was added meanwhile: its own tick runs
            withAnimation(Motion.quick(reduceMotion)) { showTick = false }
        }
    }

    /// The dictionary for the current query, a quarter second after typing stops; only when it will show.
    private func lookUpDictionary() async {
        let typed = query.trimmingCharacters(in: .whitespacesAndNewlines), key = WordSearch.fold(query)
        guard key.count >= 2, Self.offersDictionary(words, typed, WordSearch.results(words, query)) else { return }
        try? await Task.sleep(for: .milliseconds(250))
        guard !Task.isCancelled else { return }
        let found = (try? await RetAInClient.shared.dictionary(typed)) ?? []
        guard !Task.isCancelled else { return }
        dictionary = found; dictionaryFor = key
    }

    private func row(_ w: Word, _ hit: WordSearch.Hit?) -> some View {
        NavigationLink(value: w) {
            VStack(alignment: .leading) {
                HStack {
                    Text(highlighted(w.word)).font(.system(.body, design: .serif).weight(.semibold)).foregroundStyle(Color.ink)
                    if let r = w.rarity { RarityIcon(band: r.band, scale: 0.6).accessibilityLabel(r.label) }
                    if let n = w.servings, n > 0 { Text("· \(n)").foregroundStyle(.secondary).font(.caption) }
                    if w.isUnverified { Text("Unverified").font(.caption2).foregroundStyle(.orange) }
                    if w.note?.isEmpty == false { Image(systemName: "note.text").font(.caption).foregroundStyle(.secondary).accessibilityLabel("Has a note") }
                    if hit != nil, w.status == "retained" { Text("retained").font(.caption2).foregroundStyle(.green) }
                }
                switch hit?.field {
                case .note?: Text("Your note: " + highlighted(hit?.snippet ?? "")).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                case .meaning?: Text(highlighted(hit?.snippet ?? "")).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                default: Text(w.firstDefinition).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
        }
        .accessibilityIdentifier("word-\(w.word)")   // one of yours, not a dictionary row (D94)
        .swipeActions(edge: .trailing) {
            Button("Delete", role: .destructive) { Task { await set(w, "deleted") } }
            if w.status != "retained" { Button("Retained") { Task { await set(w, "retained") } }.tint(.green) }
            if w.status != "learning" { Button("Retain again") { Task { await set(w, "learning") } }.tint(.orange) }  // D71: starts over
        }
    }

    /// The search terms in bold, ignoring case and accents (the same rules as matching).
    private func highlighted(_ text: String) -> AttributedString {
        var out = AttributedString(text)
        guard searching else { return out }
        for term in WordSearch.fold(query).split(separator: " ") {
            var from = out.startIndex
            while let r = out[from...].range(of: String(term), options: [.caseInsensitive, .diacriticInsensitive]) {
                out[r].inlinePresentationIntent = .stronglyEmphasized
                from = r.upperBound
            }
        }
        return out
    }

    private var groups: [(String, [Word])] { Self.groups(words, show: show, sort: sort) }

    /// Learning, then retained (or just one of them), each sorted A–Z ignoring case and accents, or by when
    /// it was saved (the id breaks same-day ties). Search keeps its own ranking (D63).
    static func groups(_ words: [Word], show: WordsShow = .all, sort: WordsSort = .az) -> [(String, [Word])] {
        let statuses = show == .all ? ["learning", "retained"] : [show.rawValue]
        return statuses.compactMap { s in  // deleted words never come back from the server (D62)
            let l = words.filter { $0.status == s }.sorted { a, b in
                switch sort {
                case .az: return a.word.localizedStandardCompare(b.word) == .orderedAscending
                case .newest: return (a.added, a.id) > (b.added, b.id)
                case .oldest: return (a.added, a.id) < (b.added, b.id)
                }
            }
            return l.isEmpty ? nil : (s, l)
        }
    }
    private func openPending() {
        guard let id = openWordId, let w = words.first(where: { $0.id == id }) else { return }
        path = [w]; openWordId = nil
    }
    private func load() async {
        do {
            words = try await RetAInClient.shared.words(); error = nil; loaded = true
            WordsStore.replaceAll(words); WidgetCenter.shared.reloadAllTimelines()
        } catch { self.error = error.localizedDescription }
    }
    private func set(_ w: Word, _ status: String) async {
        do {
            if status == "deleted" { _ = try await RetAInClient.shared.deleteWord(w.id) }
            else { _ = try await RetAInClient.shared.setWordStatus(w.id, status) }
            await load()
        } catch { self.error = error.localizedDescription }
    }
}

/// D94: the word the Words tab is previewing.
struct Previewed: Identifiable, Hashable {
    let word: String
    var id: String { word }
}
