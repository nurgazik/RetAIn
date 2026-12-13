import SwiftUI

/// Settings, opened from the Profile tab (D76; it was a tab of its own until then).
struct SettingsView: View {
    @Environment(SessionState.self) private var session
    @State private var me: Me?
    @State private var serverURL = SessionStore.defaults.string(forKey: "serverURL") ?? ""
    @State private var reminder = PracticeReminder.isOn
    @AppStorage(Appearance.key, store: SessionStore.defaults) private var appearance = Appearance.system

    var body: some View {
        Form {
            Section("Account") {
                if let me {
                    LabeledContent("User", value: me.email ?? me.userId)
                    LabeledContent("Learning words", value: "\(me.learningWords)")
                    LabeledContent("Reads", value: "\(me.pieces)")
                    LabeledContent("Spend today", value: String(format: "$%.3f", me.spendTodayUsd ?? 0))
                    LabeledContent("Spend this month", value: String(format: "$%.2f", me.spendMonthUsd ?? 0))
                }
                Button("Sign out", role: .destructive) { SessionStore.token = nil; session.signedIn = false }
            }
            .listRowBackground(Color.card)
            Section("Appearance") {
                Picker("Appearance", selection: $appearance) {
                    ForEach(Appearance.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented).accessibilityIdentifier("appearance")
            }
            .listRowBackground(Color.card)
            Section("Practice") {
                Toggle("Daily reminder at 7 pm", isOn: $reminder)
                    .onChange(of: reminder) { _, on in
                        if on { Task { reminder = await PracticeReminder.enable() } } else { PracticeReminder.disable() }
                    }
            }
            .listRowBackground(Color.card)
            Section("Server") {
                LabeledContent("Default", value: (Bundle.main.object(forInfoDictionaryKey: "RETAIN_SERVER") as? String) ?? "")
                TextField("Override URL (blank = default)", text: $serverURL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    .onSubmit { SessionStore.setServerURL(serverURL) }
            }
            .listRowBackground(Color.card)
            Section { Text("Adapted with AI to carry your words: phrasing may be added or changed, facts should not be — check the original for anything that matters.").font(.footnote).foregroundStyle(.secondary) }
                .listRowBackground(Color.card)
        }
        .notebookList()   // D70
        .navigationTitle("Settings")
        .task { me = try? await RetAInClient.shared.me() }
    }
}
