import SwiftUI
import SwiftData

struct JourneyView: View {
    @Environment(\.modelContext) private var context
    @Bindable var habit: Habit
    @Query(sort: \Reflection.weekStart, order: .reverse) private var reflections: [Reflection]
    @State private var showNext = false

    var body: some View {
        let today = Date()
        let thisWeek = WeekMath.weekStart(for: today)
        let statuses = habit.statusByDay()
        let snap = GraceEngine.snapshot(start: habit.startDay, today: today, statuses: statuses)
        let cells = GraceEngine.lastDays(28, today: today, start: habit.startDay, statuses: statuses)
        let current = reflections.first { Calendar.current.isDate($0.weekStart, inSameDayAs: thisWeek) }
        let past = reflections.filter { !Calendar.current.isDate($0.weekStart, inSameDayAs: thisWeek) }
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        stat("\(snap.showingUpRun)", "showing up\n(never missed twice)")
                        stat("\(snap.showedUpTotal)", "days showed up\nin total")
                        stat("\(snap.twoMinuteTotal)", "two-minute\ndays")
                    }
                    .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                }
                if snap.isRooted {
                    Section {
                        Label("This habit is rooted. Keep it going, and when you're ready, add the next one.", systemImage: "leaf.fill")
                            .foregroundStyle(.tint)
                        Button("Start my next habit") { showNext = true }
                    }
                }
                Section("Last 4 weeks") {
                    VStack(spacing: 10) {
                        ForEach(0..<4, id: \.self) { w in DayDots(cells: Array(cells[(w * 7)..<(w * 7 + 7)]), size: 26) }
                    }
                    .padding(.vertical, 6)
                    Text("Full circle: did it. Light circle: two-minute version. Empty: missed, and that's okay.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    ReflectionEditor(weekStart: thisWeek, existing: current)
                } header: { Text("This week's reflection") } footer: { Text("A few honest words. No grades.") }
                if !past.isEmpty {
                    Section("Past reflections") {
                        ForEach(past) { r in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Week of \(r.weekStart.formatted(date: .abbreviated, time: .omitted))").font(.headline)
                                if !r.wentWell.isEmpty { Text("Went well: \(r.wentWell)").font(.subheadline) }
                                if !r.nextSmallStep.isEmpty { Text("Next step: \(r.nextSmallStep)").font(.subheadline).foregroundStyle(.secondary) }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            .navigationTitle("Journey")
            .sheet(isPresented: $showNext) { NavigationStack { HabitSetupView(isReplacing: true) } }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title.bold()).foregroundStyle(.tint)
            Text(label).font(.caption).multilineTextAlignment(.center).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct ReflectionEditor: View {
    @Environment(\.modelContext) private var context
    let weekStart: Date
    let existing: Reflection?
    @State private var wentWell = ""
    @State private var gotInTheWay = ""
    @State private var next = ""
    @State private var loaded = false
    @State private var saved = false

    var body: some View {
        Group {
            TextField("What went well?", text: $wentWell, axis: .vertical)
            TextField("What got in the way?", text: $gotInTheWay, axis: .vertical)
            TextField("One small step for next week", text: $next, axis: .vertical)
            Button(saved ? "Saved" : "Save reflection") { save() }
                .disabled(wentWell.isEmpty && gotInTheWay.isEmpty && next.isEmpty)
        }
        .onAppear {
            guard !loaded, let e = existing else { return }
            wentWell = e.wentWell; gotInTheWay = e.gotInTheWay; next = e.nextSmallStep; loaded = true
        }
    }

    private func save() {
        let r = existing ?? Reflection(weekStart: weekStart)
        if existing == nil { context.insert(r) }
        r.wentWell = wentWell; r.gotInTheWay = gotInTheWay; r.nextSmallStep = next; r.updatedAt = .now
        try? context.save()
        saved = true
    }
}
