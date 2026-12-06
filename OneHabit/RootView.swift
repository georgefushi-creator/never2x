import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage(Keys.onboardingDone) private var onboardingDone = false
    @Query(filter: #Predicate<Habit> { $0.isActive == true }, sort: \Habit.createdAt, order: .reverse) private var active: [Habit]
    @State private var tab: Int = {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-startTab"), i + 1 < a.count, let n = Int(a[i + 1]) { return n }
        return 0
    }()

    var body: some View {
        Group {
            if let habit = active.first {
                TabView(selection: $tab) {
                    TodayView(habit: habit).tabItem { Label("Today", systemImage: "sun.max") }.tag(0)
                    JourneyView(habit: habit).tabItem { Label("Journey", systemImage: "calendar") }.tag(1)
                    PlanView(habit: habit).tabItem { Label("Plan", systemImage: "list.bullet.clipboard") }.tag(2)
                    SettingsView().tabItem { Label("Settings", systemImage: "gearshape") }.tag(3)
                }
            } else if !onboardingDone {
                OnboardingView()
            } else {
                NavigationStack { HabitSetupView() }
            }
        }
    }
}

struct DayDots: View {
    let cells: [DayCell]
    var size: CGFloat = 30

    var body: some View {
        HStack(spacing: 6) {
            ForEach(cells) { c in
                VStack(spacing: 4) {
                    dot(c.state)
                    Text(c.day.formatted(.dateTime.weekday(.narrow))).font(.caption2).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(c.accessibilityText)
            }
        }
    }

    @ViewBuilder func dot(_ s: DayCell.State) -> some View {
        switch s {
        case .full: Circle().fill(Color.accentColor).frame(width: size, height: size)
                .overlay(Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white))
        case .twoMinute: Circle().fill(Color.accentColor.opacity(0.45)).frame(width: size, height: size)
                .overlay(Text("2").font(.caption.bold()).foregroundStyle(.white))
        case .missed: Circle().strokeBorder(Color.secondary.opacity(0.5), lineWidth: 2).frame(width: size, height: size)
        case .open: Circle().strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [3, 3])).frame(width: size, height: size)
        case .beforeStart: Circle().fill(Color.secondary.opacity(0.1)).frame(width: size, height: size)
        }
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }
}
