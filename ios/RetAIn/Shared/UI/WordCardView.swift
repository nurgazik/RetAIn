import AVFoundation
import SwiftUI

/// A word's card (D48): meanings in Wiktionary's order with the model's examples, the IPA and
/// a speak button, badges for AI-written and unverified words, the user's note (D59), credits.
/// Used by the word list, the capture screen and the reader's bottom sheet.
struct WordCardView: View {
    let word: Word
    /// Status buttons ("Mark as retained", "Delete" → "deleted", D62) and "See it in action" (D75); nil hides them
    /// (capture screen).
    var onStatus: ((String) -> Void)?
    /// Saves the note and returns the saved word; nil makes the note read-only.
    var onNote: ((String) async throws -> Word)?
    /// Where the card was opened (reader | practice | words): opening it and playing the pronunciation are
    /// recorded as look-ups (D74). nil records nothing (the capture screen right after saving).
    var surface: String?

    @State private var note: String?   // as last saved from this card
    @State private var draft = ""
    @State private var editing = false
    @State private var saving = false
    @State private var noteError: String?
    @State private var watching = false   // PlayPhrase's clips in the in-app browser (D75)
    @State private var allMeanings = false   // D81: a long card shows its first meanings until "Show all"
    @State private var moreExamples: Set<Int> = []   // meanings (by index) whose other examples are open
    @State private var savedWords: Set<String> = []  // D92: which similar words are already saved (tinted)
    @State private var filled: Card?   // the card once its examples arrived (save first, write later)
    @State private var writing = false
    @FocusState private var focused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    static let noteLimit = 1000   // the service's limit
    /// D81: meanings shown before "Show all N meanings"; the server writes examples for this many (MAX_EXAMPLE_SENSES).
    static let firstMeanings = 5

    /// How many of `count` meanings the card shows (D81).
    static func shownMeanings(_ count: Int, all: Bool) -> Int { all ? count : min(count, firstMeanings) }

    init(word: Word, surface: String? = nil, onStatus: ((String) -> Void)? = nil,
         onNote: ((String) async throws -> Word)? = nil) {
        self.word = word; self.surface = surface; self.onStatus = onStatus; self.onNote = onNote
        _note = State(initialValue: word.note)
    }

    var body: some View {
        content.task(id: word.id) {
            allMeanings = false; moreExamples = []   // D81: every opening starts collapsed
            savedWords = Set((WordsStore.load() ?? []).filter { $0.status != "deleted" }.map { $0.word.lowercased() })
            if let surface { EventQueue.shared.lookedUp("card", wordId: word.id, surface: surface) }
            filled = nil
            await fillExamples()
        }
    }

    private var shownCard: Card? { filled ?? word.card }
    /// Shown only when its parts spell the headword on screen (a card cached under another form shows the plain word).
    private var anatomy: Anatomy? {
        guard let c = shownCard, let a = c.anatomy, a.parts.map(\.text).joined().lowercased() == c.headword.lowercased()
        else { return nil }
        return a
    }

    /// A word just added is saved before the model writes its examples (they follow within seconds). If the
    /// card opens without them, it asks for them: the server writes them now, or returns them if they've landed.
    private func fillExamples() async {
        guard let c = word.card, c.source == "wiktionary",
              c.senses.prefix(Self.firstMeanings).contains(where: { $0.examples.isEmpty }) else { return }
        writing = true; defer { writing = false }
        if let full = try? await RetAInClient.shared.lookupWithExamples(c.headword) {
            withAnimation(Motion.quick(reduceMotion)) { filled = full.card }
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                noteBlock
                if word.isUnverified {
                    Label("Sorry, we couldn't find this word's meaning. Check the spelling, or archive it.", systemImage: "questionmark.circle")
                        .font(.callout).foregroundStyle(.secondary)
                }
                if let card = shownCard {
                    let shown = Self.shownMeanings(card.senses.count, all: allMeanings)
                    ForEach(Self.groups(Array(card.senses.prefix(shown))), id: \.first) { g in meanings(g) }
                    if shown < card.senses.count {
                        Button("Show all \(card.senses.count) meanings") { allMeanings = true }
                            .font(.callout.weight(.bold)).buttonStyle(.borderless)
                            .accessibilityIdentifier("show-all-meanings")
                    }
                    if writing {
                        HStack(spacing: 8) { ProgressView(); Text("Writing examples…").foregroundStyle(.secondary) }
                            .font(.subheadline)
                    }
                } else if !word.definition.isEmpty {
                    Text(word.definition).font(.body)
                }
                actions
                credits
                if surface != nil { GifRow(word: shownCard?.headword ?? word.word).padding(.top, 8) }  // D80: test period only
                if surface != nil { WordStatsView(wordId: word.id).padding(.top, 8) }  // D74: every stat, for review
            }
            .padding()
        }
        .background(Color.paper)   // D70
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                if let a = anatomy {
                    AnatomyHeadword(anatomy: a)   // D103: how the word is built
                } else {
                    Text(shownCard?.headword ?? word.word).font(.system(.largeTitle, design: .serif).bold()).foregroundStyle(Color.ink)   // D100
                }
                if word.typed == nil, let h = shownCard?.headword, h != word.word {
                    Text("from “\(word.word)”").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Text(Word.statusLabel(word.status)).chip()
            }
            if let a = anatomy { AnatomyHeadword.literal(a).padding(.top, 4) }
            if let t = word.typed {   // D96: saved as the real word; own line, so a long word keeps its width
                Text("you typed “\(t)”").font(.subheadline).foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                if let ipa = shownCard?.ipa, !ipa.isEmpty {
                    Text(ipa.map(\.ipa).joined(separator: "  ")).font(.callout).foregroundStyle(.secondary)
                }
                if !word.isUnverified {
                    Button {
                        Speech.say(shownCard?.headword ?? word.word)
                        if let surface { EventQueue.shared.lookedUp("listen", wordId: word.id, surface: surface) }
                    } label: { Image(systemName: "speaker.wave.2") }
                        .buttonStyle(.borderless).accessibilityLabel("Pronounce")
                }
                if let r = word.rarity { RarityButton(rarity: r) }  // D61/D90: how often you'd meet it; tap for the legend
                if shownCard?.source == "model" { badge("Written by AI") }
                if word.isUnverified { badge("Unverified") }
            }
        }
    }

    /// The user's note, first under the word: it's theirs, so it outranks the dictionary.
    @ViewBuilder private var noteBlock: some View {
        if editing {
            VStack(alignment: .leading, spacing: 8) {
                TextField("A translation, an example of your own, anything", text: $draft, axis: .vertical)
                    .lineLimit(3...10).textFieldStyle(.plain).font(.system(.title3, design: .serif).italic()).foregroundStyle(Color.brandText)
                    .focused($focused).noteCard()
                    .onChange(of: draft) { _, d in if d.count > Self.noteLimit { draft = String(d.prefix(Self.noteLimit)) } }
                    .accessibilityIdentifier("note-field")
                HStack {
                    Button("Save") { Task { await save() } }.buttonStyle(FlatButtonStyle(height: 44)).disabled(saving)
                        .accessibilityIdentifier("note-save")
                    Button("Cancel") { editing = false; noteError = nil }.buttonStyle(FlatButtonStyle(kind: .secondary, height: 44)).disabled(saving)
                    if saving { ProgressView() }
                }
                if let noteError { Text(noteError).font(.caption).foregroundStyle(.red) }
            }
            .onAppear { focused = true }
        } else if let note, !note.isEmpty {
            VStack(alignment: .leading, spacing: 0) {  // D70: a note card, the one place with ruled lines
                HStack {
                    Text("your note").font(.caption.weight(.semibold)).foregroundStyle(Color.inkSoft)
                    Spacer()
                    if onNote != nil { Button("Edit") { draft = note; editing = true }.font(.caption.weight(.bold)).buttonStyle(.borderless) }
                }
                Text(note).font(.system(.title3, design: .serif).italic()).foregroundStyle(Color.brandText)
                    .textSelection(.enabled).accessibilityIdentifier("note-text")
            }
            .noteCard()
        } else if onNote != nil {
            Button { draft = ""; editing = true } label: { Label("Add a note", systemImage: "square.and.pencil") }
                .buttonStyle(FlatButtonStyle(kind: .secondary, height: 44)).fixedSize().accessibilityIdentifier("note-add")
        }
    }

    private func save() async {
        guard let onNote else { return }
        saving = true; defer { saving = false }
        do { note = try await onNote(draft).note; editing = false; noteError = nil }
        catch { noteError = "Couldn't save the note. \(error.localizedDescription)" }
    }

    /// A run of meanings with the same word type, under one heading, numbered within it (a dictionary's layout);
    /// a lone meaning gets no number.
    private func meanings(_ g: MeaningGroup) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            if let pos = g.pos {
                Text(Self.posName(pos)).font(.system(.body, design: .serif)).fontDesign(.serif).italic()
                    .foregroundStyle(Color.inkSoft).accessibilityAddTraits(.isHeader)
            }
            ForEach(Array(g.senses.enumerated()), id: \.offset) { n, s in
                sense(g.senses.count > 1 ? n + 1 : nil, s, key: g.first + n)
            }
        }
        .padding(.top, 4)
    }

    /// The definition leads; under it one quiet line of similar words, then one example with the word marked,
    /// the rest behind "N more examples".
    private func sense(_ n: Int?, _ s: Card.Sense, key: Int) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if let n { Text("\(n).").font(.body.monospacedDigit()).foregroundStyle(.secondary) }
            VStack(alignment: .leading, spacing: 6) {
                Text(gloss(s)).font(.body).foregroundStyle(Color.ink)
                if let synonyms = s.synonyms, !synonyms.isEmpty {   // D92: tap one for its meaning; add it from there
                    SynonymRow(words: synonyms, from: shownCard?.headword ?? word.word, saved: savedWords) { savedWords.insert($0) }
                }
                let open = moreExamples.contains(key)
                VStack(alignment: .leading, spacing: 12) {   // room between examples: each is its own sentence
                    ForEach(open ? s.examples : Array(s.examples.prefix(1)), id: \.self) { e in
                        Text(Self.marked(e, shownCard?.headword ?? word.word)).font(.system(.body, design: .serif))
                            .foregroundStyle(Color.ink).lineSpacing(3)
                    }
                }
                .padding(.leading, 14)   // D100: a sentence in New York beside a highlighter bar, as in the sketch
                .overlay(alignment: .leading) {
                    Capsule().fill(Color.highlighter).frame(width: 3).accessibilityHidden(true)
                }
                .padding(.top, 6)
                if !open, s.examples.count > 1 {
                    let more = s.examples.count - 1
                    Button { withAnimation(Motion.quick(reduceMotion)) { _ = moreExamples.insert(key) } } label: {
                        HStack(spacing: 4) {   // a link with a chevron: says "opens more here"
                            Text("\(more) more example\(more == 1 ? "" : "s")")
                            Image(systemName: "chevron.down").font(.caption.weight(.bold))
                        }
                        .padding(.vertical, 6).contentShape(Rectangle())
                    }
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.brandText).buttonStyle(.borderless)
                    .accessibilityIdentifier("more-examples")
                }
            }
        }
    }

    /// Wiktionary's qualifiers ("countable", "transitive"), quiet and after the definition (founder, D93): the
    /// meaning comes first.
    private func gloss(_ s: Card.Sense) -> AttributedString {
        let labels = s.tags.filter { !Self.noiseTags.contains($0) }
        var out = AttributedString(s.gloss)
        if !labels.isEmpty {
            var l = AttributedString("  " + labels.joined(separator: " · "))
            l.foregroundColor = Color.secondary
            l.font = Font.footnote
            out += l
        }
        return out
    }

    @ViewBuilder private var actions: some View {
        if let onStatus {
            Button {   // D75: entertainment, counted nowhere; only logged as a "watch" look-up
                if let surface { EventQueue.shared.lookedUp("watch", wordId: word.id, surface: surface) }
                watching = true
            } label: { Label("See it in action", systemImage: "play.rectangle.fill") }
                .buttonStyle(FlatButtonStyle(kind: .secondary, height: 48))
                .accessibilityIdentifier("see-it-in-action")
                .fullScreenCover(isPresented: $watching) {
                    SafariView(url: PlayPhrase.searchURL(shownCard?.headword ?? word.word)) { watching = false }.ignoresSafeArea()
                }
            HStack {   // the status actions split the width, as plain text (D100: one bordered or filled button here)
                if !word.isUnverified, word.status == "learning" {
                    Button("Mark as retained") { onStatus("retained") }.buttonStyle(TextButtonStyle())
                }
                if word.status == "retained" {  // D71: back into practice, starting over like a new word
                    Button("Retain again") { onStatus("learning") }.buttonStyle(TextButtonStyle())
                        .accessibilityIdentifier("learn-again")
                }
                Button("Delete", role: .destructive) { onStatus("deleted") }.buttonStyle(TextButtonStyle(destructive: true))
                    .accessibilityIdentifier("delete-word")
            }
        }
    }

    @ViewBuilder private var credits: some View {
        if let card = shownCard {
            VStack(alignment: .leading, spacing: 2) {
                if card.source == "wiktionary", let s = card.sourceUrl, let url = URL(string: s) {
                    Link("Source: Wiktionary (CC BY-SA 4.0)", destination: url)
                }
                if card.senses.contains(where: { !$0.examples.isEmpty }) { Text("Examples written by AI") }
                if card.rarity != nil, let url = URL(string: "https://github.com/rspeer/wordfreq") {
                    Link("How common: wordfreq (CC BY-SA 4.0)", destination: url)
                }
            }
            .font(.caption2).foregroundStyle(.secondary).padding(.top, 6)
        }
    }

    private func badge(_ s: String) -> some View {
        Text(s).chip(fill: .highlighter.opacity(0.6))
    }

    /// Consecutive meanings that share a word type. Wiktionary's order is kept, so a type that comes back
    /// later (a second etymology) gets a heading again.
    struct MeaningGroup { let pos: String?; let first: Int; let senses: [Card.Sense] }
    static func groups(_ senses: [Card.Sense]) -> [MeaningGroup] {
        var out: [MeaningGroup] = []
        for (i, s) in senses.enumerated() {
            if let last = out.last, last.pos == s.pos { out[out.count - 1] = MeaningGroup(pos: last.pos, first: last.first, senses: last.senses + [s]) }
            else { out.append(MeaningGroup(pos: s.pos, first: i, senses: [s])) }
        }
        return out
    }

    static func posName(_ pos: String) -> String { ["adj": "adjective", "adv": "adverb"][pos] ?? pos }

    /// Where the word sits in an example: the headword or a form of it ("reneging" for "renege"), by the
    /// engine's six-letter stem rule (ReaderView.match), with a final "e" dropped so "-ing" forms match too.
    static func wordRanges(in text: String, headword: String) -> [Range<String.Index>] {
        let h = headword.lowercased()
        if h.contains(" ") {   // a phrase ("home page"): every place it appears, ignoring case
            var out: [Range<String.Index>] = [], from = text.startIndex
            while let r = text.range(of: h, options: .caseInsensitive, range: from..<text.endIndex) { out.append(r); from = r.upperBound }
            return out
        }
        let stem = String((h.count > 4 && h.hasSuffix("e") ? String(h.dropLast()) : h).prefix(6))
        return text.ranges(of: /[A-Za-z][A-Za-z'’]*/).filter { text[$0].lowercased().hasPrefix(stem) }
    }

    /// The example with the word marked by the highlighter, the app's sign for "your word".
    static func marked(_ text: String, _ headword: String) -> AttributedString {
        var out = AttributedString(text)
        for r in wordRanges(in: text, headword: headword) {
            guard let a = Range(r, in: out) else { continue }
            out[a].backgroundColor = Color.highlighter.opacity(0.45)
            out[a].foregroundColor = Color.ink
        }
        return out
    }

    /// Wiktionary qualifiers that read as noise on a card ("also", "usually"…).
    private static let noiseTags: Set<String> = ["also", "usually", "specifically", "broadly", "form-of", "with", "often", "sometimes"]
}

/// Apple's on-device speech for the speak button: free, offline, no per-recording credits (D48).
enum Speech {
    private static let synth = AVSpeechSynthesizer()
    static func say(_ text: String) {
        let u = AVSpeechUtterance(string: text)
        u.voice = AVSpeechSynthesisVoice(language: "en-US")
        synth.stopSpeaking(at: .immediate)
        synth.speak(u)
    }
}
