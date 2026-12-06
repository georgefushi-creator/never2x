import SwiftUI
import SwiftData

struct PlanView: View {
    @Environment(\.modelContext) private var context
    @AppStorage(Keys.faithMode) private var faithMode = false
    @AppStorage(Keys.quietStart) private var quietStart = 22 * 60
    @AppStorage(Keys.quietEnd) private var quietEnd = 7 * 60
    @Bindable var habit: Habit
    @State private var showReplace = false
    @State private var confirmReplace = false
    @State private var note: String?

    var body: some View {
        let laws = Laws.titles(for: habit.kind)
        NavigationStack {
            Form {
                Section("Habit") {
                    TextField("Name", text: $habit.name)
                    LabeledContent("Kind", value: habit.kind.short)
                    TextField("I am someone who…", text: $habit.identity, axis: .vertical)
                }
                Section {
                    TextField(habit.kind == .build ? "After I…" : "When…", text: $habit.stackAfter)
                    if habit.kind == .breakHabit { TextField("How I hide the cue", text: $habit.hideCue, axis: .vertical) }
                    else { TextField("Where", text: $habit.place) }
                    Toggle("Cue time", isOn: Binding(get: { habit.cueMinutes >= 0 }, set: { on in habit.cueMinutes = on ? 8 * 60 : -1; if !on { habit.remindersOn = false } }))
                    if habit.cueMinutes >= 0 {
                        DatePicker("Time", selection: timeBinding, displayedComponents: .hourAndMinute)
                        Toggle("Gentle reminder", isOn: $habit.remindersOn)
                    }
                } header: { Text("1 · \(laws.cue) (cue)") } footer: {
                    if let note { Text(note).foregroundStyle(.orange) }
                }
                Section("2 · \(laws.craving) (craving)") {
                    TextField(habit.kind == .build ? "Pair it with something I enjoy" : "What it really costs me", text: $habit.craving, axis: .vertical)
                }
                Section {
                    TextField("Two-minute version", text: $habit.twoMinuteVersion, axis: .vertical)
                    TextField(habit.kind == .build ? "On a good day" : "What makes it harder", text: $habit.fullVersion, axis: .vertical)
                } header: { Text("3 · \(laws.response) (response)") } footer: { Text("The two-minute version always counts.") }
                Section("4 · \(laws.reward) (reward)") {
                    TextField(habit.kind == .build ? "How I'll celebrate" : "How I'll make it unsatisfying", text: $habit.reward, axis: .vertical)
                }
                Section {
                    Button("Start a different habit", role: .destructive) { confirmReplace = true }
                } footer: { Text("One habit at a time. Your history for this one is kept.") }
            }
            .navigationTitle("Plan")
            .onChange(of: habit.remindersOn) { resync() }
            .onChange(of: habit.cueMinutes) { resync() }
            .onDisappear { try? context.save() }
            .alert("Start a different habit?", isPresented: $confirmReplace) {
                Button("Choose a new habit") { showReplace = true }
                Button("Keep this one", role: .cancel) {}
            } message: { Text("This one moves to your history. You can only work on one habit at a time.") }
            .sheet(isPresented: $showReplace) { NavigationStack { HabitSetupView(isReplacing: true) } }
        }
    }

    private var timeBinding: Binding<Date> {
        Binding(get: {
            let m = max(habit.cueMinutes, 0)
            return Calendar.current.date(bySettingHour: m / 60, minute: m % 60, second: 0, of: .now) ?? .now
        }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            habit.cueMinutes = (c.hour ?? 0) * 60 + (c.minute ?? 0)
        })
    }

    private func resync() {
        try? context.save()
        Task { note = await Reminders.sync(habit: habit, faith: faithMode, quietStart: quietStart, quietEnd: quietEnd) }
    }
}
