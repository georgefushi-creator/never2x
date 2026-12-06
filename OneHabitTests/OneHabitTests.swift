import XCTest
import SwiftData
@testable import OneHabit

final class GraceEngineTests: XCTestCase {
    var cal: Calendar = {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "America/Chicago")!; return c
    }()
    lazy var start = cal.date(from: DateComponents(year: 2026, month: 11, day: 1, hour: 9))!
    func day(_ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: cal.startOfDay(for: start))! }
    func map(_ p: [CheckInStatus?]) -> [Date: CheckInStatus] {
        var m: [Date: CheckInStatus] = [:]
        for (i, s) in p.enumerated() { if let s { m[day(i)] = s } }
        return m
    }

    func testDayOneIsOpenNotMissed() {
        let s = GraceEngine.snapshot(start: start, today: day(0), statuses: [:], calendar: cal)
        XCTAssertNil(s.todayStatus)
        XCTAssertEqual(s.showingUpRun, 0)
        XCTAssertFalse(s.missedYesterday)
        XCTAssertEqual(s.daysCountedLast7, 0)
        XCTAssertTrue(GraceEngine.message(for: s, twoMinute: "Read one page").hasPrefix("Day one"))
    }

    func testSingleMissDoesNotResetRun() {
        let s = GraceEngine.snapshot(start: start, today: day(4), statuses: map([.full, .full, .missed, .twoMinute, .full]), calendar: cal)
        XCTAssertEqual(s.showingUpRun, 4)
        XCTAssertEqual(s.todayStatus, .full)
        XCTAssertEqual(s.showedUpLast7, 4)
        XCTAssertEqual(s.daysCountedLast7, 5)
        XCTAssertEqual(s.twoMinuteTotal, 1)
    }

    func testUnloggedPastDayPromptsNeverMissTwice() {
        let s = GraceEngine.snapshot(start: start, today: day(2), statuses: map([.full, nil]), calendar: cal)
        XCTAssertTrue(s.missedYesterday)
        XCTAssertFalse(s.returningAfterBreak)
        XCTAssertTrue(GraceEngine.message(for: s, twoMinute: "Read one page").contains("Never miss twice"))
    }

    func testDoubleMissRestartsGentlyWithoutShame() {
        let s = GraceEngine.snapshot(start: start, today: day(4), statuses: map([.full, .full, .missed, .missed]), calendar: cal)
        XCTAssertEqual(s.showingUpRun, 0)
        XCTAssertTrue(s.returningAfterBreak)
        let msg = GraceEngine.message(for: s, twoMinute: "Read one page")
        XCTAssertTrue(msg.contains("begin again"))
        XCTAssertEqual(s.showedUpTotal, 2, "total never goes down")
        for word in ["fail", "broke", "lost", "streak"] { XCTAssertFalse(msg.lowercased().contains(word)) }
    }

    func testMissingTodayAfterYesterdayEndsRun() {
        let s = GraceEngine.snapshot(start: start, today: day(3), statuses: map([.full, .full, .missed, .missed]), calendar: cal)
        XCTAssertEqual(s.showingUpRun, 0)
        XCTAssertTrue(GraceEngine.message(for: s, twoMinute: "x").contains("No shame"))
    }

    func testRootedAfterThirtyMostlyShowingUpDays() {
        var p: [CheckInStatus?] = Array(repeating: .full, count: 30)
        for i in [3, 9, 15, 21, 27] { p[i] = .missed }
        XCTAssertTrue(GraceEngine.snapshot(start: start, today: day(29), statuses: map(p), calendar: cal).isRooted)
        XCTAssertFalse(GraceEngine.snapshot(start: start, today: day(20), statuses: map(Array(p.prefix(21))), calendar: cal).isRooted)
    }

    func testLastDaysCells() {
        let cells = GraceEngine.lastDays(7, today: day(2), start: start, statuses: map([.full, .twoMinute]), calendar: cal)
        XCTAssertEqual(cells.map(\.state), [.beforeStart, .beforeStart, .beforeStart, .beforeStart, .full, .twoMinute, .open])
    }
}

final class ContentTests: XCTestCase {
    func testQuietHoursWrapMidnight() {
        XCTAssertTrue(Reminders.isQuiet(23 * 60, start: 22 * 60, end: 7 * 60))
        XCTAssertTrue(Reminders.isQuiet(6 * 60 + 59, start: 22 * 60, end: 7 * 60))
        XCTAssertFalse(Reminders.isQuiet(7 * 60, start: 22 * 60, end: 7 * 60))
        XCTAssertFalse(Reminders.isQuiet(12 * 60, start: 22 * 60, end: 7 * 60))
        XCTAssertTrue(Reminders.isQuiet(13 * 60, start: 12 * 60, end: 14 * 60))
        XCTAssertFalse(Reminders.isQuiet(13 * 60, start: 0, end: 0))
    }

    func testStackSentence() {
        XCTAssertEqual(Laws.stackSentence(stackAfter: "I pour my coffee", twoMinute: "Read one page", kind: .build), "After I pour my coffee, I will read one page.")
        XCTAssertEqual(Laws.stackSentence(stackAfter: "I feel the urge", twoMinute: "Put the phone down", kind: .breakHabit), "When I feel the urge, I will put the phone down.")
        XCTAssertEqual(Laws.stackSentence(stackAfter: "", twoMinute: "Stretch", kind: .build), "Stretch")
        XCTAssertEqual(Laws.titles(for: .breakHabit).cue, "Make it invisible")
    }

    func testFaithOffByDefaultAndRotates() {
        XCTAssertNil(Faith.prompt(for: .now, enabled: false))
        let a = Faith.prompt(for: Date(timeIntervalSince1970: 1_780_000_000), enabled: true)
        let b = Faith.prompt(for: Date(timeIntervalSince1970: 1_780_086_400), enabled: true)
        XCTAssertNotNil(a); XCTAssertNotEqual(a, b)
        XCTAssertFalse(Templates.available(kind: .build, faith: false).contains { $0.faithOnly })
        XCTAssertTrue(Templates.available(kind: .build, faith: true).contains { $0.faithOnly })
    }

    func testHelpNumbers() {
        XCTAssertEqual(Help.lifelineCall.absoluteString, "tel:988")
        XCTAssertEqual(Help.samhsaCall.absoluteString, "tel:18006624357")
    }
}

final class StorageTests: XCTestCase {
    @MainActor
    func testOneActiveHabitAndOneCheckInPerDay() throws {
        let container = Storage.makeContainer(inMemory: true)  // keep alive: contexts hold it weakly
        let ctx = container.mainContext
        let a = try HabitStore.startNew(Habit(name: "Water", kind: .build), in: ctx)
        a.setStatus(.full, on: .now, in: ctx)
        a.setStatus(.twoMinute, on: .now, in: ctx)
        try ctx.save()
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<CheckIn>()), 1)
        XCTAssertEqual(a.statusByDay().values.first, .twoMinute)
        a.setStatus(nil, on: .now, in: ctx)
        try ctx.save()
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<CheckIn>()), 0)
        let b = try HabitStore.startNew(Habit(name: "Walk", kind: .build), in: ctx)
        XCTAssertFalse(a.isActive)
        XCTAssertNotNil(a.archivedAt)
        XCTAssertEqual(HabitStore.active(in: ctx)?.id, b.id)
        try HabitStore.deleteEverything(in: ctx)
        XCTAssertEqual(try ctx.fetchCount(FetchDescriptor<Habit>()), 0)
    }
}
