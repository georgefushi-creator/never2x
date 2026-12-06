import Foundation
import UserNotifications

struct HabitTemplate: Identifiable, Equatable {
    var name: String
    var kind: HabitKind
    var identity: String
    var twoMinute: String
    var stackAfter: String
    var faithOnly = false
    var id: String { name }
}

enum Templates {
    static let all: [HabitTemplate] = [
        .init(name: "Drink a glass of water", kind: .build, identity: "takes care of my body", twoMinute: "Fill one glass and take a sip", stackAfter: "I start the coffee"),
        .init(name: "Walk after lunch", kind: .build, identity: "moves every day", twoMinute: "Walk to the end of the hall and back", stackAfter: "I finish lunch"),
        .init(name: "Stretch", kind: .build, identity: "is gentle with my body", twoMinute: "One seated stretch", stackAfter: "I sit down at my desk"),
        .init(name: "Phone out of the bedroom", kind: .build, identity: "protects my sleep", twoMinute: "Put the phone on the kitchen charger", stackAfter: "I brush my teeth"),
        .init(name: "Read", kind: .build, identity: "is a reader", twoMinute: "Read one page", stackAfter: "I get into bed"),
        .init(name: "Quiet reflection", kind: .build, identity: "makes room to think", twoMinute: "Sit quietly for two minutes", stackAfter: "I pour my morning coffee"),
        .init(name: "Prayer and one verse", kind: .build, identity: "starts the day with God", twoMinute: "Read one verse and pray one sentence", stackAfter: "I pour my morning coffee", faithOnly: true),
        .init(name: "Doomscrolling", kind: .breakHabit, identity: "is present with the people around me", twoMinute: "Put the phone face down for two minutes", stackAfter: "I feel the urge to scroll"),
        .init(name: "Late-night phone use", kind: .breakHabit, identity: "protects my sleep", twoMinute: "Turn on Sleep Focus at 10 pm", stackAfter: "it's 10 pm"),
        .init(name: "Putting things off", kind: .breakHabit, identity: "does the next small thing", twoMinute: "Open the task and do two minutes of it", stackAfter: "I notice I'm avoiding something"),
    ]

    static func available(kind: HabitKind, faith: Bool) -> [HabitTemplate] {
        all.filter { $0.kind == kind && (faith || !$0.faithOnly) }
    }
}

/// The four laws, worded for building or (inverted) for breaking a habit.
enum Laws {
    static func titles(for kind: HabitKind) -> (cue: String, craving: String, response: String, reward: String) {
        kind == .build
            ? ("Make it obvious", "Make it attractive", "Make it easy", "Make it satisfying")
            : ("Make it invisible", "Make it unattractive", "Make it difficult", "Make it unsatisfying")
    }

    static func stackSentence(stackAfter: String, twoMinute: String, kind: HabitKind) -> String {
        let a = stackAfter.trimmingCharacters(in: .whitespacesAndNewlines)
        let b = twoMinute.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !a.isEmpty, !b.isEmpty else { return b }
        return kind == .build ? "After \(a), I will \(lowerFirst(b))." : "When \(a), I will \(lowerFirst(b))."
    }

    static func lowerFirst(_ s: String) -> String { s.prefix(1).lowercased() + s.dropFirst() }
}

struct FaithPrompt: Equatable {
    var verse: String
    var reference: String
    var prayer: String
}

/// Optional faith mode, off by default. Verses are King James Version (public domain).
enum Faith {
    static let verses: [(String, String)] = [
        ("It is of the LORD's mercies that we are not consumed, because his compassions fail not. They are new every morning: great is thy faithfulness.", "Lamentations 3:22-23"),
        ("And let us not be weary in well doing: for in due season we shall reap, if we faint not.", "Galatians 6:9"),
        ("My grace is sufficient for thee: for my strength is made perfect in weakness.", "2 Corinthians 12:9"),
        ("This is the day which the LORD hath made; we will rejoice and be glad in it.", "Psalm 118:24"),
        ("Commit thy works unto the LORD, and thy thoughts shall be established.", "Proverbs 16:3"),
        ("And whatsoever ye do, do it heartily, as to the Lord, and not unto men.", "Colossians 3:23"),
        ("Come unto me, all ye that labour and are heavy laden, and I will give you rest.", "Matthew 11:28"),
        ("I can do all things through Christ which strengtheneth me.", "Philippians 4:13"),
        ("But they that wait upon the LORD shall renew their strength.", "Isaiah 40:31"),
    ]

    static let prayers = [
        "Lord, help me take one small faithful step today.",
        "Thank you for new mercies this morning. Help me begin again.",
        "Give me strength for the small thing in front of me.",
        "Help me steward my body and my time well today.",
        "When I miss, remind me that your grace is enough.",
    ]

    static func prompt(for date: Date, enabled: Bool, calendar: Calendar = .current) -> FaithPrompt? {
        guard enabled else { return nil }
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let v = verses[day % verses.count]
        return FaithPrompt(verse: v.0, reference: v.1, prayer: prayers[day % prayers.count])
    }
}

enum Reminders {
    static let identifier = "onehabit.cue"

    /// Quiet hours may wrap past midnight (e.g. 22:00 -> 07:00).
    static func isQuiet(_ minute: Int, start: Int, end: Int) -> Bool {
        if start == end { return false }
        return start < end ? (minute >= start && minute < end) : (minute >= start || minute < end)
    }

    static func body(for habit: Habit, faith: Bool) -> (title: String, body: String) {
        let sentence = Laws.stackSentence(stackAfter: habit.stackAfter, twoMinute: habit.twoMinuteVersion, kind: habit.kind)
        let base = sentence.isEmpty ? "Two minutes counts." : sentence + " Two minutes counts."
        return (habit.name, faith ? base + " Grace for today." : base)
    }

    static func timeText(_ minutes: Int) -> String {
        guard minutes >= 0 else { return "No time set" }
        var c = DateComponents(); c.hour = minutes / 60; c.minute = minutes % 60
        let d = Calendar.current.date(from: c) ?? .now
        return d.formatted(date: .omitted, time: .shortened)
    }

    /// Schedules (or clears) the one daily local notification. Returns a user-facing problem, if any.
    @MainActor
    static func sync(habit: Habit?, faith: Bool, quietStart: Int, quietEnd: Int) async -> String? {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
        guard let habit, habit.isActive, habit.remindersOn, habit.cueMinutes >= 0 else { return nil }
        if isQuiet(habit.cueMinutes, start: quietStart, end: quietEnd) {
            return "Your cue time is inside quiet hours, so no reminder will be sent."
        }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return "Notifications are off for Never 2X. You can turn them on in Settings." }
        let text = body(for: habit, faith: faith)
        let content = UNMutableNotificationContent()
        content.title = text.title
        content.body = text.body
        content.sound = .default
        var when = DateComponents(); when.hour = habit.cueMinutes / 60; when.minute = habit.cueMinutes % 60
        let req = UNNotificationRequest(identifier: identifier, content: content,
                                        trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: true))
        do { try await center.add(req) } catch { return "Couldn't schedule the reminder." }
        return nil
    }
}

enum Help {
    static let lifelineCall = URL(string: "tel:988")!
    static let lifelineText = URL(string: "sms:988")!
    static let lifelineChat = URL(string: "https://988lifeline.org/get-help/")!
    static let samhsaCall = URL(string: "tel:18006624357")!
    static let samhsaPage = URL(string: "https://www.samhsa.gov/find-help/helplines/national-helpline")!
}
