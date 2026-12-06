import Foundation
import SwiftData

/// Fictional sample data for simulator screenshots only (DEBUG, launched with -seedDemo).
enum DemoData {
    static func seedIfRequested(_ context: ModelContext, now: Date = .now, calendar: Calendar = .current) {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-seedDemo"), HabitStore.active(in: context) == nil else { return }
        let start = calendar.date(byAdding: .day, value: -26, to: now)!
        let h = Habit(name: "Walk after lunch", kind: .build, startDay: start)
        h.identity = "moves every day"
        h.stackAfter = "I finish lunch"
        h.place = "Around the block"
        h.cueMinutes = 12 * 60 + 30
        h.twoMinuteVersion = "Walk to the end of the hall and back"
        h.fullVersion = "Walk for 15 minutes"
        h.craving = "Listen to my favorite podcast only while walking"
        h.reward = "Mark it done and enjoy a cold glass of water"
        try? HabitStore.startNew(h, in: context)
        let pattern: [CheckInStatus?] = [.full, .full, .twoMinute, .full, nil, .full, .full, .full, .twoMinute, .full,
                                         .missed, .missed, .full, .full, .twoMinute, .full, .full, nil, .full, .full,
                                         .full, .twoMinute, .full, .missed, .full, .twoMinute]
        for (i, s) in pattern.enumerated() {
            guard let s, let d = calendar.date(byAdding: .day, value: i, to: start) else { continue }
            h.setStatus(s, on: d, in: context)
        }
        let r = Reflection(weekStart: WeekMath.weekStart(for: calendar.date(byAdding: .day, value: -7, to: now)!))
        r.wentWell = "Walked five days, even on the tired ones."
        r.gotInTheWay = "Rainy Thursday."
        r.nextSmallStep = "Keep an umbrella by the door."
        context.insert(r)
        try? context.save()
        #endif
    }
}
