import Foundation
import SwiftData

enum HabitKind: String, CaseIterable, Identifiable, Codable {
    case build, breakHabit
    var id: String { rawValue }
    var label: String { self == .build ? "Build a habit" : "Break a habit" }
    var short: String { self == .build ? "Build" : "Break" }
}

enum CheckInStatus: String, CaseIterable, Identifiable, Codable {
    case full, twoMinute, missed
    var id: String { rawValue }
    var showedUp: Bool { self != .missed }
    var label: String {
        switch self {
        case .full: return "Did it"
        case .twoMinute: return "Did the 2-minute version"
        case .missed: return "Not today"
        }
    }
}

@Model
final class Habit {
    var id: UUID = UUID()
    var createdAt: Date = Date()
    /// First day that counts (start of day).
    var startDay: Date = Date()
    var kindRaw: String = HabitKind.build.rawValue
    var name: String = ""
    /// Identity-based habit: "I am someone who ..."
    var identity: String = ""
    /// Habit stacking: "After I ..."
    var stackAfter: String = ""
    var place: String = ""
    /// Cue time in minutes after midnight, or -1 for none.
    var cueMinutes: Int = -1
    var remindersOn: Bool = false
    /// Law 2 (craving): make it attractive / for breaking, unattractive.
    var craving: String = ""
    /// Law 3 (response): the two-minute version.
    var twoMinuteVersion: String = ""
    /// Full version on a good day; for breaking, what makes it harder.
    var fullVersion: String = ""
    /// Law 4 (reward): make it satisfying / for breaking, unsatisfying.
    var reward: String = ""
    /// For breaking a habit, law 1 inverted: make the cue invisible.
    var hideCue: String = ""
    var isActive: Bool = true
    var archivedAt: Date?
    @Relationship(deleteRule: .cascade, inverse: \CheckIn.habit)
    var checkIns: [CheckIn] = []

    init(name: String, kind: HabitKind, startDay: Date = .now, calendar: Calendar = .current) {
        self.name = name
        self.kindRaw = kind.rawValue
        self.startDay = calendar.startOfDay(for: startDay)
    }

    var kind: HabitKind { HabitKind(rawValue: kindRaw) ?? .build }

    func statusByDay(calendar: Calendar = .current) -> [Date: CheckInStatus] {
        var map: [Date: CheckInStatus] = [:]
        for c in checkIns { map[calendar.startOfDay(for: c.day)] = c.status }
        return map
    }

    /// One check-in per day: replaces any existing one for that day. nil clears the day.
    @discardableResult
    func setStatus(_ status: CheckInStatus?, on day: Date, in context: ModelContext, calendar: Calendar = .current) -> CheckIn? {
        let d = calendar.startOfDay(for: day)
        for c in checkIns where calendar.isDate(c.day, inSameDayAs: d) { context.delete(c) }
        checkIns.removeAll { calendar.isDate($0.day, inSameDayAs: d) }
        guard let status else { return nil }
        let c = CheckIn(day: d, status: status)
        context.insert(c)
        checkIns.append(c)
        return c
    }
}

@Model
final class CheckIn {
    var id: UUID = UUID()
    var day: Date = Date()
    var statusRaw: String = CheckInStatus.full.rawValue
    var createdAt: Date = Date()
    var habit: Habit?

    init(day: Date, status: CheckInStatus) {
        self.day = day
        self.statusRaw = status.rawValue
    }

    var status: CheckInStatus { CheckInStatus(rawValue: statusRaw) ?? .full }
}

@Model
final class Reflection {
    var id: UUID = UUID()
    var weekStart: Date = Date()
    var wentWell: String = ""
    var gotInTheWay: String = ""
    var nextSmallStep: String = ""
    var updatedAt: Date = Date()

    init(weekStart: Date) { self.weekStart = weekStart }
}

enum HabitStore {
    /// Only one habit is active at a time. Starting a new one archives the current one.
    @discardableResult
    static func startNew(_ habit: Habit, in context: ModelContext, now: Date = .now) throws -> Habit {
        let active = try context.fetch(FetchDescriptor<Habit>(predicate: #Predicate { $0.isActive == true }))
        for h in active { h.isActive = false; h.archivedAt = now; h.remindersOn = false }
        habit.isActive = true
        context.insert(habit)
        try context.save()
        return habit
    }

    static func active(in context: ModelContext) -> Habit? {
        var d = FetchDescriptor<Habit>(predicate: #Predicate { $0.isActive == true }, sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        d.fetchLimit = 1
        return try? context.fetch(d).first
    }

    static func deleteEverything(in context: ModelContext) throws {
        try context.delete(model: CheckIn.self)
        try context.delete(model: Habit.self)
        try context.delete(model: Reflection.self)
        try context.save()
    }
}
