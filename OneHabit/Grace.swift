import Foundation

/// The "never miss twice" engine. No shame streaks: one miss never resets anything.
struct GraceSnapshot: Equatable {
    var todayStatus: CheckInStatus?
    /// Days showed up (full or two-minute) since the last time two days in a row were missed.
    var showingUpRun: Int
    var showedUpLast7: Int
    var daysCountedLast7: Int
    var showedUpTotal: Int
    var twoMinuteTotal: Int
    var missedYesterday: Bool
    /// Yesterday and the day before were both missed (and today is still open).
    var returningAfterBreak: Bool
    var daysSinceStart: Int
    var isRooted: Bool
}

enum GraceEngine {
    static let rootedWindow = 30
    static let rootedMinimum = 24

    /// Past days with no check-in count as missed. Today with no check-in is still open.
    static func snapshot(start: Date, today: Date, statuses: [Date: CheckInStatus], calendar: Calendar = .current) -> GraceSnapshot {
        let startDay = calendar.startOfDay(for: start)
        let todayDay = calendar.startOfDay(for: today)
        let normalized = Dictionary(statuses.map { (calendar.startOfDay(for: $0.key), $0.value) }, uniquingKeysWith: { _, b in b })
        let span = max(0, calendar.dateComponents([.day], from: startDay, to: todayDay).day ?? 0)

        var past: [Bool] = []
        var showedUpTotal = 0, twoMinuteTotal = 0
        for i in 0..<span {
            let d = calendar.date(byAdding: .day, value: i, to: startDay)!
            let s = normalized[d]
            let up = s?.showedUp ?? false
            past.append(up)
            if up { showedUpTotal += 1 }
            if s == .twoMinute { twoMinuteTotal += 1 }
        }
        let todayStatus = normalized[todayDay]
        if let t = todayStatus { if t.showedUp { showedUpTotal += 1 }; if t == .twoMinute { twoMinuteTotal += 1 } }

        var run = 0, consecutiveMiss = 0
        for up in past {
            if up { run += 1; consecutiveMiss = 0 } else {
                consecutiveMiss += 1
                if consecutiveMiss >= 2 { run = 0 }
            }
        }
        if todayStatus?.showedUp == true { run += 1 }
        if todayStatus == .missed && past.last == false { run = 0 }

        let missedYesterday = past.last == false
        let returning = todayStatus == nil && past.count >= 2 && past[past.count - 1] == false && past[past.count - 2] == false

        var last7 = 0, counted = 0
        for back in 0..<7 {
            guard let d = calendar.date(byAdding: .day, value: -back, to: todayDay), d >= startDay else { break }
            let s = normalized[d]
            if back == 0 && s == nil { continue }
            counted += 1
            if s?.showedUp == true { last7 += 1 }
        }

        var lastWindowUp = 0
        for back in 0..<rootedWindow {
            guard let d = calendar.date(byAdding: .day, value: -back, to: todayDay), d >= startDay else { break }
            if normalized[d]?.showedUp == true { lastWindowUp += 1 }
        }
        let rooted = span + 1 >= rootedWindow && lastWindowUp >= rootedMinimum

        return GraceSnapshot(todayStatus: todayStatus, showingUpRun: run, showedUpLast7: last7, daysCountedLast7: counted,
                             showedUpTotal: showedUpTotal, twoMinuteTotal: twoMinuteTotal, missedYesterday: missedYesterday,
                             returningAfterBreak: returning, daysSinceStart: span, isRooted: rooted)
    }

    /// Gentle, grace-based message for the Today screen.
    static func message(for s: GraceSnapshot, twoMinute: String) -> String {
        let small = twoMinute.isEmpty ? "the smallest version" : twoMinute.prefix(1).lowercased() + twoMinute.dropFirst()
        switch s.todayStatus {
        case .full?: return "You showed up today. That's who you're becoming."
        case .twoMinute?: return "Two minutes counts. You kept the door open."
        case .missed?:
            return s.missedYesterday
                ? "Two hard days. No shame and no starting over. Tomorrow, begin again with \(small)."
                : "One miss doesn't end the story. Tomorrow, just \(small)."
        case nil:
            if s.returningAfterBreak { return "Welcome back. You don't have to start over, just begin again: \(small)." }
            if s.missedYesterday { return "Yesterday slipped, and that's okay. Never miss twice: \(small) is enough today." }
            if s.daysSinceStart == 0 { return "Day one. Start small: \(small)." }
            return "Today, \(small) is enough."
        }
    }

    static func lastDays(_ n: Int, today: Date, start: Date, statuses: [Date: CheckInStatus], calendar: Calendar = .current) -> [DayCell] {
        let todayDay = calendar.startOfDay(for: today)
        let startDay = calendar.startOfDay(for: start)
        return (0..<n).reversed().map { back in
            let d = calendar.date(byAdding: .day, value: -back, to: todayDay)!
            let state: DayCell.State
            if d < startDay { state = .beforeStart }
            else if let s = statuses[d] { state = s == .full ? .full : s == .twoMinute ? .twoMinute : .missed }
            else { state = back == 0 ? .open : .missed }
            return DayCell(day: d, state: state)
        }
    }
}

struct DayCell: Identifiable, Equatable {
    enum State: Equatable { case full, twoMinute, missed, open, beforeStart }
    var day: Date
    var state: State
    var id: Date { day }
    var accessibilityText: String {
        let d = day.formatted(.dateTime.weekday(.wide).month().day())
        switch state {
        case .full: return "\(d): did it"
        case .twoMinute: return "\(d): two-minute version"
        case .missed: return "\(d): missed"
        case .open: return "\(d): not checked in yet"
        case .beforeStart: return "\(d): before you started"
        }
    }
}

enum WeekMath {
    static func weekStart(for date: Date, calendar: Calendar = .current) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }
}
