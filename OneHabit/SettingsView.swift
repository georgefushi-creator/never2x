import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @AppStorage(Keys.faithMode) private var faithMode = false
    @AppStorage(Keys.quietStart) private var quietStart = 22 * 60
    @AppStorage(Keys.quietEnd) private var quietEnd = 7 * 60
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: $faithMode) { Label("Faith mode", systemImage: "book") }
                } footer: { Text("Off by default. Adds a daily Bible verse (KJV) and a short prayer prompt, and offers prayer as a habit idea.") }
                Section {
                    DatePicker("Quiet hours start", selection: minuteBinding($quietStart), displayedComponents: .hourAndMinute)
                    DatePicker("Quiet hours end", selection: minuteBinding($quietEnd), displayedComponents: .hourAndMinute)
                } header: { Text("Reminders") } footer: { Text("One gentle reminder a day at your cue time, never during quiet hours. Turn it on or off in Plan.") }
                Section {
                    NavigationLink { GetHelpView() } label: { Label("Get help now", systemImage: "heart.text.square") }
                    NavigationLink { PrivacyView() } label: { Label("Privacy", systemImage: "lock") }
                }
                Section {
                    Label("Apple Health (sleep and steps)", systemImage: "heart").foregroundStyle(.secondary)
                } header: { Text("Coming later") } footer: { Text("A future version may let you choose to show your own sleep and steps. Nothing is read from Health in this version.") }
                Section { Button("Delete all my data", role: .destructive) { confirmDelete = true } }
                Section("About") {
                    LabeledContent("App", value: "Never 2X")
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                    Text("Ideas drawn from William James's \u{201C}Habit\u{201D} (1890) and James Clear's public articles on the four laws, habit stacking, and the two-minute rule.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .alert("Delete everything?", isPresented: $confirmDelete) {
                Button("Delete", role: .destructive) {
                    try? HabitStore.deleteEverything(in: context)
                    Task { _ = await Reminders.sync(habit: nil, faith: false, quietStart: 0, quietEnd: 0) }
                }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Your habit, check-ins, and reflections will be removed from this iPhone. This can't be undone.") }
        }
    }

    private func minuteBinding(_ m: Binding<Int>) -> Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: m.wrappedValue / 60, minute: m.wrappedValue % 60, second: 0, of: .now) ?? .now },
                set: { d in let c = Calendar.current.dateComponents([.hour, .minute], from: d); m.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0) })
    }
}

struct GetHelpView: View {
    var body: some View {
        List {
            Section { Text("Never 2X isn't a medical, therapy, or crisis service and can't take the place of professional care. If you're in danger, call 911.") }
            Section {
                Link(destination: Help.lifelineCall) { Label("Call 988", systemImage: "phone.fill") }
                Link(destination: Help.lifelineText) { Label("Text 988", systemImage: "message.fill") }
                Link(destination: Help.lifelineChat) { Label("Chat at 988lifeline.org", systemImage: "bubble.left.and.bubble.right.fill") }
            } header: { Text("988 Suicide & Crisis Lifeline") } footer: { Text("Free, confidential, 24/7 in the United States.") }
            Section {
                Link(destination: Help.samhsaCall) { Label("Call 1-800-662-4357", systemImage: "phone.fill") }
                Link(destination: Help.samhsaPage) { Label("About the helpline", systemImage: "safari") }
            } header: { Text("SAMHSA National Helpline") } footer: { Text("Free, confidential, 24/7 treatment referral and information, in English and Spanish.") }
        }
        .navigationTitle("Get help")
    }
}

struct PrivacyView: View {
    var body: some View {
        List {
            Link("Privacy Policy", destination: URL(string: "https://georgefushi-creator.github.io/never2x/privacy.html")!)
            Label("Your habit, check-ins, and reflections are saved only on this iPhone.", systemImage: "iphone")
            Label("Not synced to iCloud and left out of device backups.", systemImage: "icloud.slash")
            Label("No account, no sign-in, no ads, no analytics, no tracking. The app makes no network requests.", systemImage: "wifi.slash")
            Label("Reminders are local notifications scheduled on this phone.", systemImage: "bell")
            Label("Delete everything any time in Settings.", systemImage: "trash")
        }
        .navigationTitle("Privacy")
    }
}
