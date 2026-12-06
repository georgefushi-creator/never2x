import SwiftUI
import SwiftData
import UIKit

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @AppStorage(Keys.faithMode) private var faithMode = false
    @Bindable var habit: Habit
    @State private var showHelp = false

    var body: some View {
        let today = Date()
        let statuses = habit.statusByDay()
        let snap = GraceEngine.snapshot(start: habit.startDay, today: today, statuses: statuses)
        let plan = Laws.stackSentence(stackAfter: habit.stackAfter, twoMinute: habit.twoMinuteVersion, kind: habit.kind)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(habit.kind == .build ? "Building" : "Breaking").font(.caption.weight(.bold)).textCase(.uppercase).foregroundStyle(.secondary)
                        Text(habit.name).font(.title.bold())
                        if !habit.identity.isEmpty { Text("I am someone who \(habit.identity).").foregroundStyle(.secondary) }
                    }
                    .accessibilityElement(children: .combine)

                    Card {
                        Text(GraceEngine.message(for: snap, twoMinute: habit.twoMinuteVersion))
                            .font(.title3.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        if !plan.isEmpty { Label(plan, systemImage: "link").font(.subheadline).foregroundStyle(.secondary) }
                        if habit.cueMinutes >= 0 {
                            Label(Reminders.timeText(habit.cueMinutes) + (habit.place.isEmpty ? "" : " · \(habit.place)"), systemImage: "clock")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }

                    checkInButtons(snap)

                    Card {
                        HStack {
                            Text("Last 7 days").font(.headline)
                            Spacer()
                            Text("Showed up \(snap.showedUpLast7) of \(max(snap.daysCountedLast7, 1))").font(.subheadline).foregroundStyle(.secondary)
                        }
                        DayDots(cells: GraceEngine.lastDays(7, today: today, start: habit.startDay, statuses: statuses))
                        Text("Never miss twice. One miss never resets anything.").font(.footnote).foregroundStyle(.secondary)
                    }

                    if let p = Faith.prompt(for: today, enabled: faithMode) {
                        Card {
                            Label("For today", systemImage: "book").font(.headline).foregroundStyle(Color("Warm"))
                            Text("\u{201C}\(p.verse)\u{201D}").font(.body).italic()
                            Text(p.reference + " (KJV)").font(.caption).foregroundStyle(.secondary)
                            Divider()
                            Text("Pray: \(p.prayer)").font(.subheadline)
                        }
                        .accessibilityElement(children: .combine)
                    }

                    Button { showHelp = true } label: {
                        Label("Having a hard day? Get help", systemImage: "heart.text.square")
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Today")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showHelp) { NavigationStack { GetHelpView() } }
        }
    }

    @ViewBuilder private func checkInButtons(_ snap: GraceSnapshot) -> some View {
        VStack(spacing: 10) {
            ForEach(CheckInStatus.allCases) { s in
                let selected = snap.todayStatus == s
                Button { record(selected ? nil : s) } label: {
                    HStack {
                        Image(systemName: icon(s))
                        Text(s.label)
                        Spacer()
                        if selected { Image(systemName: "checkmark.circle.fill") }
                    }
                    .font(.headline)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(selected ? tint(s) : Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(selected ? Color.white : Color.primary)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
                .accessibilityHint(selected ? "Double tap to clear today's check-in" : "Records today")
            }
        }
    }

    private func icon(_ s: CheckInStatus) -> String {
        switch s { case .full: return "checkmark.circle"; case .twoMinute: return "timer"; case .missed: return "moon.zzz" }
    }

    private func tint(_ s: CheckInStatus) -> Color {
        switch s { case .full: return .accentColor; case .twoMinute: return .accentColor.opacity(0.75); case .missed: return .gray }
    }

    private func record(_ s: CheckInStatus?) {
        habit.setStatus(s, on: .now, in: context)
        try? context.save()
        if s?.showedUp == true { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }
}
