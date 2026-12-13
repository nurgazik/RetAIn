import SwiftUI

struct ReadsView: View {
    @State private var pieces: [PieceSummary] = []
    @State private var selected: Piece?
    @State private var error: String?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            List {
                Section {   // D100: how reads get here, with its drawing; the whole screen when there are none yet
                    IllustratedRow(image: "illo-reads", title: pieces.isEmpty ? "Nothing read yet" : "Share anything you read",
                                   subtitle: "In any app, share a page or selected text to RetAIn: it comes back with your words in it.",
                                   chevron: false)
                        .padding(.vertical, 6)
                        .accessibilityElement(children: .combine)
                }
                .listRowBackground(Color.card)
                Section {
                    ForEach(pieces) { p in
                        Button { Task { await open(p) } } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(p.title ?? "Untitled").font(.system(.body, design: .serif).weight(.semibold))
                                    .foregroundStyle(Color.ink).multilineTextAlignment(.leading)
                                Text("\(String(p.createdAt.prefix(10))) · \(p.wordsUsed.count) word\(p.wordsUsed.count == 1 ? "" : "s")\(p.wordsUsed.isEmpty ? "" : ": " + p.wordsUsed.joined(separator: ", "))")
                                    .font(.caption).foregroundStyle(Color.inkSoft)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
                .listRowBackground(Color.card)
                if let error { Text(error).foregroundStyle(.red).font(.caption) }
            }
            .notebookList()   // D70
            .navigationTitle("My Reads")
            .refreshable { await load() }
            .task { await load() }
            .onChange(of: scenePhase) { _, phase in if phase == .active { Task { await load() } } }
            .sheet(item: $selected) { p in
                NavigationStack {
                    ReaderView(piece: p)
                    .navigationTitle(p.title ?? "").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { selected = nil } } }
                }
            }
        }
    }
    private func load() async {
        do { pieces = try await RetAInClient.shared.pieces().filter { $0.status == "done" }; error = nil }
        catch { self.error = error.localizedDescription }
    }
    private func open(_ s: PieceSummary) async {
        if let cached = ReadsStore.load().first(where: { $0.id == s.id }) { selected = cached; return }
        do { let p = try await RetAInClient.shared.piece(s.id); ReadsStore.save(p); selected = p }
        catch { self.error = error.localizedDescription }
    }
}
