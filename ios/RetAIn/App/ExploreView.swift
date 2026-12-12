import SwiftUI

/// D97: Explore words, the discover deck, opened from the Words tab. One word card at a time with the meaning the
/// labeller chose; swipe right (or Retain it) to save it, left (or Skip for now) to pass for now, "I know it" to pass
/// for good and move the deck to rarer words. The server records each verdict: a skipped word may come back after
/// 30 days and is gone after its second skip; retained and known words never come back. Cards come a few at a time
/// (GET /v1/discover/next, no model call); the next card's example is written ahead (POST /v1/lookup, option A).
/// No first-run goal yet (founder 2026-12-11: onboarding later); swipes earn no XP.
struct ExploreView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var queue: [DiscoverCard] = []
    @State private var loading = true
    @State private var exhausted = false
    @State private var error: String?
    @State private var drag: CGSize = .zero
    @State private var horizontal: Bool?   // a drag's direction, locked at its start: sideways swipes, up/down scrolls the card
    @State private var leaving: (word: String, dx: CGFloat)?
    @State private var retained = 0
    @State private var skipped = 0

    private let threshold: CGFloat = 110

    var body: some View {
        VStack(spacing: 18) {
            header
            ZStack {
                if let next = queue.dropFirst().first {
                    DeckCard(card: next).scaleEffect(0.95).offset(y: 14).opacity(0.7).allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if let top = queue.first {
                    DeckCard(card: top, stamp: stamp, scrollLocked: horizontal == true)
                        .offset(x: drag.width + (leaving?.word == top.word ? leaving!.dx : 0))
                        .rotationEffect(.degrees(reduceMotion ? 0 : Double(drag.width) / 22))
                        .simultaneousGesture(swipe(top))   // simultaneous: the card's own scrolling keeps working
                        .id(top.word)
                        .transition(.opacity)
                        .accessibilityIdentifier("explore-card")
                } else if loading {
                    ProgressView().frame(maxHeight: .infinity)
                } else {
                    empty
                }
            }
            .frame(maxHeight: .infinity)
            if let error { Text(error).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center) }
            if let top = queue.first { actions(top) }
        }
        .padding(.horizontal, 20).padding(.bottom, 12)
        .background(Color.paper.ignoresSafeArea())
        .task { await refill() }
        .sensoryFeedback(.gotIt, trigger: retained)
        .sensoryFeedback(.ticked, trigger: skipped)
    }

    // MARK: pieces

    private var header: some View {
        HStack {
            Button { dismiss() } label: { Image(systemName: "xmark").font(.headline) }
                .buttonStyle(.borderless).foregroundStyle(Color.ink)
                .accessibilityLabel("Close").accessibilityIdentifier("explore-close")
            Spacer()
            Text("Explore words").font(.system(.headline, design: .rounded).weight(.heavy)).foregroundStyle(Color.ink)
            Spacer()
            Text(retained > 0 ? "+\(retained)" : " ")   // words kept this time (no first-run goal yet: D97)
                .font(.system(.subheadline, design: .rounded).weight(.bold)).foregroundStyle(Color.inkSoft)
                .frame(minWidth: 44, alignment: .trailing)
                .accessibilityLabel("\(retained) retained")
        }
        .padding(.top, 8)
    }

    private func actions(_ top: DiscoverCard) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 14) {
                Button("Skip for now") { Task { await decide(top, "skipped") } }   // = swipe left; may come back in 30 days
                    .buttonStyle(ChunkyButtonStyle(kind: .secondary, height: 50))
                    .accessibilityHint("It may come back in a month").accessibilityIdentifier("explore-skip")
                Button("Retain it") { Task { await decide(top, "retained") } }      // = swipe right
                    .buttonStyle(ChunkyButtonStyle(height: 50)).accessibilityIdentifier("explore-retain")
            }
            Button("I know it") { Task { await decide(top, "known") } }             // final: never shown again
                .buttonStyle(ChunkyButtonStyle(kind: .secondary, height: 44))
                .accessibilityHint("Never shows it again, and moves to rarer words").accessibilityIdentifier("explore-known")
        }
        .disabled(leaving != nil)
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Image(systemName: "checkmark.circle").font(.largeTitle).foregroundStyle(Color.brandText)
            Text("That's every word for now.").font(.headline).foregroundStyle(Color.ink)
            Text("New ones come as you save more words.").font(.subheadline).foregroundStyle(Color.inkSoft)
            Button("Back to Words") { dismiss() }.buttonStyle(ChunkyButtonStyle(kind: .secondary, height: 44))
                .frame(maxWidth: 220).padding(.top, 8)
        }
        .frame(maxHeight: .infinity)
    }

    /// RETAIN / SKIP fading in on the card as it's dragged past half the threshold.
    private var stamp: DeckCard.Stamp? {
        guard abs(drag.width) > threshold / 2 else { return nil }
        return drag.width > 0 ? .retain : .skip
    }

    private func swipe(_ top: DiscoverCard) -> some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { v in
                if horizontal == nil { horizontal = abs(v.translation.width) > abs(v.translation.height) }
                if horizontal == true, leaving == nil { drag = CGSize(width: v.translation.width, height: 0) }
            }
            .onEnded { v in
                defer { horizontal = nil }
                guard horizontal == true else { return }
                let dx = v.translation.width + v.predictedEndTranslation.width * 0.25
                if abs(dx) > threshold {
                    Task { await decide(top, dx > 0 ? "retained" : "skipped") }
                } else {
                    withAnimation(reduceMotion ? Motion.fade : .spring(response: 0.3, dampingFraction: 0.7)) { drag = .zero }
                }
            }
    }

    // MARK: work

    /// Flies the card off (right for Retain, left otherwise), records the verdict, and keeps a few cards ahead.
    private func decide(_ card: DiscoverCard, _ verdict: String) async {
        guard leaving == nil else { return }
        error = nil
        let dx: CGFloat = verdict == "retained" ? 600 : -600
        withAnimation(reduceMotion ? Motion.fade : .easeIn(duration: 0.22)) { leaving = (card.word, dx - drag.width) }
        try? await Task.sleep(for: .milliseconds(reduceMotion ? 120 : 220))
        withAnimation(Motion.quick(reduceMotion)) {
            queue.removeAll { $0.word == card.word }
            drag = .zero
            leaving = nil
        }
        if verdict == "retained" { retained += 1 } else { skipped += 1 }
        #if DEBUG
        if ExploreDemoCards.on { return }   // UI tests' demo deck: nothing recorded
        #endif
        do {
            try await RetAInClient.shared.discoverSwipe(card.word, verdict: verdict, source: card.source,
                                                         via: card.source == "taste" ? card.because : nil)
            if verdict == "retained" { NotificationCenter.default.post(name: .wordsChanged, object: nil) }
        } catch {
            self.error = "Couldn't save that. \(error.localizedDescription)"
        }
        if queue.count < 3 { await refill() }
        await writeExamples()
    }

    /// More cards from the server, which is told the words already queued so it deals new ones.
    private func refill() async {
        guard !exhausted else { loading = false; return }
        #if DEBUG
        if ExploreDemoCards.on { queue = ExploreDemoCards.all; exhausted = true; loading = false; return }
        #endif
        do {
            let deck = try await RetAInClient.shared.discoverNext(limit: 6, holding: queue.map(\.word))
            let have = Set(queue.map(\.word))
            let fresh = deck.cards.filter { !have.contains($0.word) }
            if fresh.isEmpty { exhausted = true }
            withAnimation(Motion.quick(reduceMotion)) { queue += fresh }
        } catch {
            self.error = "Couldn't load words. \(error.localizedDescription)"
        }
        loading = false
        await writeExamples()
    }

    /// The top two cards' shown meaning gets its example written now if it has none (one model call each, ~2–5 s,
    /// kept on the shared card), so a card rarely appears without one.
    private func writeExamples() async {
        for card in queue.prefix(2) where card.shownSense?.examples.isEmpty ?? true {
            guard let full = try? await RetAInClient.shared.lookupWithExamples(card.word) else { continue }
            if let i = queue.firstIndex(where: { $0.word == card.word }) {
                withAnimation(Motion.quick(reduceMotion)) { queue[i].card = full.card }
            }
        }
    }
}

/// One deck card, after the Figma card (2026-12): the word large in serif, pronunciation with a speak button, the
/// chosen meaning with its word type, an example, similar words, and why the word is here.
struct DeckCard: View {
    enum Stamp { case retain, skip }
    let card: DiscoverCard
    var stamp: Stamp? = nil
    var scrollLocked = false
    @ScaledMetric(relativeTo: .largeTitle) private var wordSize: CGFloat = 40   // follows the reader's text size
    @State private var contentHeight: CGFloat = 0
    @State private var viewport: CGFloat = 0
    private let fade: CGFloat = 32

    /// More than fits: the card scrolls, and a fade at its foot says there's more.
    private var overflows: Bool { contentHeight > viewport + 1 }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        VStack(spacing: 0) {
            ScrollView(.vertical) {
                content
                    .padding([.horizontal, .top], 22)
                    .padding(.bottom, overflows ? fade + 8 : 12)   // the last line clears the fade when scrolled down
                    .background(GeometryReader { g in
                        Color.clear.onAppear { contentHeight = g.size.height }
                            .onChange(of: g.size.height) { _, h in contentHeight = h }
                    })
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicatorsFlash(onAppear: true)
            .scrollDisabled(scrollLocked)
            .background(GeometryReader { g in
                Color.clear.onAppear { viewport = g.size.height }.onChange(of: g.size.height) { _, h in viewport = h }
            })
            .mask {
                VStack(spacing: 0) {
                    Rectangle()
                    LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: overflows ? fade : 0)
                }
            }
            .accessibilityIdentifier("explore-card-scroll")
            if let why {
                Text(why).font(.footnote.italic()).foregroundStyle(Color.inkSoft).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding(.horizontal, 22).padding(.bottom, 18)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: 520)
        .background(Color.card, in: shape)
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.ink, lineWidth: 2))
        .background(shape.fill(Color.ink).offset(y: 5))
        // In the corner the card moves away from, like a stamp, so the word stays readable.
        .overlay(alignment: stamp == .retain ? .topLeading : .topTrailing) { stampView.padding(16) }
        .accessibilityElement(children: .contain)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(spacing: 8) {
                Text(card.word).font(.system(size: min(wordSize, 72), weight: .bold, design: .serif))
                    .foregroundStyle(Color.ink).minimumScaleFactor(0.35).lineLimit(1)
                HStack(spacing: 10) {
                    if let ipa = card.card?.ipa.first?.ipa { Text(ipa).font(.callout).foregroundStyle(Color.inkSoft) }
                    Button { Speech.say(card.word) } label: { Image(systemName: "speaker.wave.2") }
                        .buttonStyle(.borderless).foregroundStyle(Color.inkSoft).accessibilityLabel("Pronounce")
                    RarityIcon(band: card.band, scale: 0.55).accessibilityLabel(Rarity.label(card.band))
                }
                meaning.multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            if let e = card.shownSense?.examples.first {
                section("Example") {
                    Text(WordCardView.marked(e, card.word)).font(.body).foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                HStack(spacing: 8) { ProgressView().controlSize(.small); Text("Writing an example…") }
                    .font(.footnote).foregroundStyle(Color.inkSoft)
            }
            if let syn = card.shownSense?.synonyms, !syn.isEmpty {
                section("Similar") {
                    FlowLayout(spacing: 6, lineSpacing: 6) {
                        ForEach(syn, id: \.self) { s in
                            Text(s).font(.subheadline.weight(.medium)).foregroundStyle(Color.ink)
                                .padding(.horizontal, 11).padding(.vertical, 5)
                                .background(Color.paper, in: Capsule())
                        }
                    }
                }
            }
            if let origin = card.origin {
                section("Origin") {
                    Text(origin).font(.subheadline).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("explore-origin")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var meaning: some View {
        let pos = card.shownSense?.pos.map { "(\(WordCardView.posName($0))) " } ?? ""
        return (Text(pos).italic().foregroundColor(Color.inkSoft) + Text(card.shownSense?.gloss ?? card.gloss))
            .font(.body).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
    }

    private var why: String? {
        switch card.source {
        case "community": return card.readers.map { "Saved by \($0) readers" }
        case "taste": return card.because.map { "Because you retain \($0)" }
        default: return nil
        }
    }

    private func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(Color.inkSoft)
            content()
        }
    }

    @ViewBuilder private var stampView: some View {
        if let stamp {
            let retain = stamp == .retain   // filled, so it reads over the card: Retain in the main buttons' blue
            let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
            Text(retain ? "RETAIN" : "SKIP")
                .font(.system(.title2, design: .rounded).weight(.black))
                .foregroundStyle(retain ? Color.white : Color.card)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(retain ? Color.brand : Color.inkSoft, in: shape)
                .overlay(shape.strokeBorder(retain ? Color.brandEdge : Color.ink, lineWidth: 2))
                .rotationEffect(.degrees(stamp == .retain ? -8 : 8))
                .transition(.opacity)
        }
    }
}
