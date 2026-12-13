import SwiftUI

/// The product moment (PRD §8): "working the magic" phases → the piece with highlights →
/// tap-to-reveal, with each tap sent to the ledger. Used by both extensions.
struct SheetView: View {
    let text: String
    var title: String? = nil
    var url: String? = nil
    let source: String
    var meta: [String: Any]? = nil
    var sourceFields: [String: String] = [:]
    var notice: String? = nil
    let onDone: () -> Void

    enum Phase { case sending, working(String), done(Piece), failed(String) }
    @State private var phase: Phase = .sending
    @State private var elapsed = 0
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    @AppStorage(Appearance.key, store: SessionStore.defaults) private var appearance = Appearance.system
    @State private var breathe = false   // the working drawing's slow fade in and out (none under Reduce Motion)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .sending, .working:
                    VStack(spacing: 14) {   // D100: the page you shared becoming your read
                        Image("illo-working").resizable().scaledToFit().frame(maxHeight: 150).accessibilityHidden(true)
                            .opacity(breathe ? 1 : 0.7)
                            .animation(reduceMotion ? nil : .easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: breathe)
                            .onAppear { breathe = true }
                        Text("Working the magic").font(.system(.title2, design: .serif).bold()).foregroundStyle(Color.ink)
                        Text("Rewriting this just for you…").font(.callout).foregroundStyle(Color.inkSoft).multilineTextAlignment(.center)
                        Text(phaseLabel).font(.caption).foregroundStyle(Color.inkFaint)
                        Text("\(elapsed)s").font(.caption2).foregroundStyle(Color.inkFaint)
                    }.padding(24)
                case .done(let p):
                    ReaderView(piece: p)
                case .failed(let msg):
                    VStack(spacing: 12) {
                        Text("Couldn't transform this.").font(.system(.title3, design: .serif).bold()).foregroundStyle(Color.ink)
                        Text(msg).font(.callout).foregroundStyle(Color.inkSoft).multilineTextAlignment(.center)
                    }.padding(24)
                }
            }
            .safeAreaInset(edge: .top) {
                if let notice {
                    Label(notice, systemImage: "info.circle").font(.footnote).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal).padding(.vertical, 8).background(.bar)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.paper.ignoresSafeArea())   // D70
            .navigationTitle("RetAIn").navigationBarTitleDisplayMode(.inline)
            .preferredColorScheme(appearance.scheme)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { onDone() } } }
        }
        .onReceive(tick) { _ in elapsed += 1 }
        .task { await run() }
    }

    private var phaseLabel: String {
        switch phase {
        case .sending: return "sending"
        case .working(let p):
            return ["queued": "queued", "generating": "placing your words", "checking": "checking every word",
                    "regenerating": "fixing a word that didn't fit", "repairing": "polishing"][p] ?? p
        default: return ""
        }
    }

    private func run() async {
        do {
            let accepted = try await RetAInClient.shared.transform(text: text, title: title, url: url, source: source, meta: meta,
                                                                          sourceFields: sourceFields)
            for try await ev in try RetAInClient.shared.events(pieceId: accepted.pieceId) {
                switch ev {
                case .phase(let p): phase = .working(p)
                case .piece(let piece):
                    ReadsStore.save(piece)
                    phase = .done(piece)
                    return
                case .error(let e):
                    phase = .failed(e)
                    return
                }
            }
            if case .working = phase { phase = .failed("The stream ended before the piece arrived.") }
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}
