import SwiftUI
import SwiftData

struct HabitSetupView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Keys.faithMode) private var faithMode = false
    @AppStorage(Keys.quietStart) private var quietStart = 22 * 60
    @AppStorage(Keys.quietEnd) private var quietEnd = 7 * 60
    var isReplacing = false

    @State private var step = 0
    @State private var kind: HabitKind = .build
    @State private var name = ""
    @State private var identity = ""
    @State private var stackAfter = ""
    @State private var place = ""
    @State private var useTime = false
    @State private var time = Calendar.current.date(bySettingHour: 8, minute: 0, second: 0, of: .now) ?? .now
    @State private var reminders = false
    @State private var twoMinute = ""
    @State private var fullVersion = ""
    @State private var craving = ""
    @State private var reward = ""
    @State private var hideCue = ""
    @State private var problem: String?

    private let lastStep = 4

    var body: some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(step), total: Double(lastStep))
                .padding(.horizontal).padding(.top, 8)
                .accessibilityLabel("Step \(step + 1) of \(lastStep + 1)")
            Form { stepContent }
            HStack {
                if step > 0 { Button("Back") { withAnimation { step -= 1 } }.frame(minWidth: 80, minHeight: 50) }
                Spacer()
                Button(step == lastStep ? "Start my habit" : "Next") { next() }
                    .buttonStyle(.borderedProminent)
                    .font(.headline)
                    .frame(minHeight: 50)
                    .disabled(!canAdvance)
            }
            .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Heads up", isPresented: Binding(get: { problem != nil }, set: { _ in })) {
            Button("OK") { problem = nil; dismissIfReplacing() }
        } message: { Text(problem ?? "") }
    }

    private var laws: (cue: String, craving: String, response: String, reward: String) { Laws.titles(for: kind) }

    private var title: String {
        ["Choose one habit", "Who you're becoming", laws.cue, laws.response, kind == .build ? "Attractive & satisfying" : "Unattractive & unsatisfying"][step]
    }

    @ViewBuilder private var stepContent: some View {
        switch step {
        case 0:
            Section {
                Picker("Kind", selection: $kind) { ForEach(HabitKind.allCases) { Text($0.label).tag($0) } }
                    .pickerStyle(.segmented)
            } footer: { Text("Just one at a time. When it's rooted, you can add the next one.") }
            Section("Ideas") {
                ForEach(Templates.available(kind: kind, faith: faithMode)) { t in
                    Button { apply(t) } label: {
                        HStack {
                            Text(t.name).foregroundStyle(.primary)
                            Spacer()
                            if name == t.name { Image(systemName: "checkmark").foregroundStyle(.tint) }
                        }
                    }
                    .accessibilityAddTraits(name == t.name ? .isSelected : [])
                }
            }
            Section("Or write your own") {
                TextField(kind == .build ? "e.g. Journal for a minute" : "e.g. Late-night snacking", text: $name)
            }
        case 1:
            Section {
                TextField("takes care of my body", text: $identity, axis: .vertical)
            } header: { Text("I am someone who…") } footer: {
                Text("Every time you show up, it's a vote for this person. Small votes add up.")
            }
        case 2:
            if kind == .breakHabit {
                Section {
                    TextField("e.g. I scroll in bed", text: $stackAfter)
                } header: { Text("When does it usually happen? When…") }
                Section {
                    TextField("e.g. Charge the phone in the kitchen", text: $hideCue, axis: .vertical)
                } header: { Text("Make the cue invisible") } footer: { Text("Change your space so the trigger is out of sight.") }
            } else {
                Section {
                    TextField("e.g. I pour my morning coffee", text: $stackAfter)
                } header: { Text("Habit stacking: After I…") } footer: { Text("Tie it to something you already do every day.") }
                Section("Where") { TextField("e.g. At the kitchen table", text: $place) }
            }
            Section {
                Toggle("Set a cue time", isOn: $useTime)
                if useTime {
                    DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    Toggle("Gentle reminder at this time", isOn: $reminders)
                }
            } footer: {
                if useTime && Reminders.isQuiet(minutes(time), start: quietStart, end: quietEnd) {
                    Text("This time is inside your quiet hours, so no reminder will be sent.").foregroundStyle(.orange)
                } else {
                    Text("Reminders are optional and only on this phone. You'll be asked for permission.")
                }
            }
        case 3:
            Section {
                TextField(kind == .build ? "e.g. Read one page" : "e.g. Put the phone face down", text: $twoMinute, axis: .vertical)
            } header: { Text(kind == .build ? "The two-minute version" : "The two-minute replacement") } footer: {
                Text("Small enough for your lowest-energy day. This always counts as showing up.")
            }
            Section(kind == .build ? "On a good day (optional)" : "Make it difficult (optional)") {
                TextField(kind == .build ? "e.g. Read for 20 minutes" : "e.g. Log out of the app at night", text: $fullVersion, axis: .vertical)
            }
        default:
            Section {
                TextField(kind == .build ? "e.g. Only listen to my podcast while walking" : "e.g. Remember how tired I feel the next day",
                          text: $craving, axis: .vertical)
            } header: { Text(laws.craving) } footer: {
                Text(kind == .build ? "Pair it with something you enjoy." : "Remind yourself what it really costs you.")
            }
            Section {
                TextField(kind == .build ? "e.g. Mark it done and take a breath" : "e.g. Tell a friend when I slip",
                          text: $reward, axis: .vertical)
            } header: { Text(laws.reward) }
            Section("Your plan") {
                Text(Laws.stackSentence(stackAfter: stackAfter, twoMinute: twoMinute, kind: kind)).font(.headline)
                if !identity.isEmpty { Text("I am someone who \(identity).").foregroundStyle(.secondary) }
            }
        }
    }

    private var canAdvance: Bool {
        switch step {
        case 0: return !name.trimmingCharacters(in: .whitespaces).isEmpty
        case 3: return !twoMinute.trimmingCharacters(in: .whitespaces).isEmpty
        default: return true
        }
    }

    private func apply(_ t: HabitTemplate) {
        name = t.name
        if identity.isEmpty { identity = t.identity }
        if twoMinute.isEmpty { twoMinute = t.twoMinute }
        if stackAfter.isEmpty { stackAfter = t.stackAfter }
    }

    private func minutes(_ d: Date) -> Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: d)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }

    private func next() {
        if step < lastStep { withAnimation { step += 1 }; return }
        let h = Habit(name: name.trimmingCharacters(in: .whitespaces), kind: kind)
        h.identity = identity; h.stackAfter = stackAfter; h.place = place
        h.cueMinutes = useTime ? minutes(time) : -1
        h.remindersOn = useTime && reminders
        h.twoMinuteVersion = twoMinute; h.fullVersion = fullVersion; h.craving = craving; h.reward = reward; h.hideCue = hideCue
        do {
            try HabitStore.startNew(h, in: context)
        } catch { problem = "Couldn't save your habit: \(error.localizedDescription)"; return }
        Task {
            if let msg = await Reminders.sync(habit: h, faith: faithMode, quietStart: quietStart, quietEnd: quietEnd) { problem = msg }
            else { dismissIfReplacing() }
        }
    }

    private func dismissIfReplacing() { if isReplacing { dismiss() } }
}
