import Domain
import Foundation
import Testing

struct WeeklyStreakTests {
    private enum Weekday {
        static let sunday = 1
        static let monday = 2
    }

    private let calendar = Calendar.gregorian(firstWeekday: Weekday.monday)

    // Wednesday 16 Dec 2026. Monday weeks: 14–20 (this), 7–13, 30 Nov–6 Dec, 23–29 Nov.
    private func now() throws -> Date { try calendar.at(2026, 12, 16) }

    @Test("Consecutive weeks that hit the target build the streak")
    func consecutiveWeeksCount() throws {
        let history = StreakHistory(
            weeklyTarget: 2,
            workouts: try [(11, 30), (12, 1), (12, 7), (12, 9), (12, 14), (12, 15)].map {
                try calendar.at(2026, $0, $1)
            }
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try now())

        #expect(summary == StreakSummary(weeks: 3, daysThisWeek: 2, targetThisWeek: 2))
    }

    @Test("An unfinished current week doesn't break the streak")
    func currentWeekInProgressKeepsStreak() throws {
        let history = StreakHistory(
            weeklyTarget: 2,
            workouts: [try calendar.at(2026, 12, 7), try calendar.at(2026, 12, 8)]
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try now())

        #expect(summary.weeks == 1)
        #expect(summary.daysThisWeek == 0)
    }

    @Test("A missed week ends the streak")
    func missedWeekBreaks() throws {
        let history = StreakHistory(
            weeklyTarget: 1,
            workouts: [try calendar.at(2026, 11, 23), try calendar.at(2026, 12, 7)]
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try now())

        #expect(summary.weeks == 1)
    }

    @Test("Two workouts on one day count as one day")
    func sameDayCountsOnce() throws {
        let morning = try calendar.at(2026, 12, 7, hour: 7)
        let evening = try calendar.at(2026, 12, 7, hour: 19)
        let history = StreakHistory(weeklyTarget: 2, workouts: [morning, evening])

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try now())

        #expect(summary.weeks == 0)
    }

    @Test("Each excused day lowers that week's target by one")
    func excusedDayLowersTarget() throws {
        let history = StreakHistory(
            weeklyTarget: 3,
            workouts: [try calendar.at(2026, 12, 7), try calendar.at(2026, 12, 9)],
            excusedDays: [try calendar.at(2026, 12, 12)]
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try now())

        #expect(summary.weeks == 1)
    }

    @Test("A week fully on vacation pauses the streak instead of breaking it")
    func vacationWeekPauses() throws {
        let vacation = try (7...13).map { try calendar.at(2026, 12, $0) }
        let history = StreakHistory(
            weeklyTarget: 1,
            workouts: [try calendar.at(2026, 12, 1), try calendar.at(2026, 12, 14)],
            excusedDays: vacation
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try now())

        #expect(summary.weeks == 2)
    }

    @Test("A frozen week pauses the streak instead of breaking it")
    func frozenWeekPauses() throws {
        let history = StreakHistory(
            weeklyTarget: 1,
            workouts: [try calendar.at(2026, 12, 1), try calendar.at(2026, 12, 14)],
            frozenWeeks: [try calendar.at(2026, 12, 10)]
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try now())

        #expect(summary.weeks == 2)
    }

    @Test(
        "Weeks start on the calendar's first weekday",
        arguments: [(Weekday.monday, 1), (Weekday.sunday, 2)]
    )
    func respectsFirstWeekday(firstWeekday: Int, expectedWeeks: Int) throws {
        let calendar = Calendar.gregorian(firstWeekday: firstWeekday)
        // Monday 7 Dec and Sunday 13 Dec share a Monday week but sit in different Sunday weeks.
        let history = StreakHistory(
            weeklyTarget: 1,
            workouts: [try calendar.at(2026, 12, 7), try calendar.at(2026, 12, 13)]
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try calendar.at(2026, 12, 16))

        #expect(summary.weeks == expectedWeeks)
    }

    @Test("A week spanning New Year is one week")
    func yearEndWeekIsOneWeek() throws {
        let history = StreakHistory(
            weeklyTarget: 2,
            workouts: [
                try calendar.at(2026, 12, 22), try calendar.at(2026, 12, 24), try calendar.at(2026, 12, 29),
                try calendar.at(2027, 1, 2),
            ]
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try calendar.at(2027, 1, 2, hour: 18))

        #expect(summary == StreakSummary(weeks: 2, daysThisWeek: 2, targetThisWeek: 2))
    }

    @Test("Late-night workouts either side of a DST change land in the right weeks")
    func dstBoundary() throws {
        // US clocks spring forward on Sunday 14 Mar 2027.
        let calendar = Calendar.gregorian(firstWeekday: Weekday.monday, timeZone: "America/New_York")
        let history = StreakHistory(
            weeklyTarget: 1,
            workouts: [
                try calendar.at(2027, 3, 7, hour: 23, minute: 30),
                try calendar.at(2027, 3, 14, hour: 23, minute: 30),
                try calendar.at(2027, 3, 15, hour: 0, minute: 30),
            ]
        )

        let summary = WeeklyStreak(calendar: calendar).summary(of: history, now: try calendar.at(2027, 3, 15, hour: 12))

        #expect(summary.weeks == 3)
    }

    @Test("Days are read in the calendar's time zone, not UTC")
    func usesCalendarTimeZone() throws {
        let losAngeles = Calendar.gregorian(firstWeekday: Weekday.monday, timeZone: "America/Los_Angeles")
        // 22:00 Sunday 13 Dec in Los Angeles is already Monday 14 Dec in UTC.
        let sundayNight = try losAngeles.at(2026, 12, 13, hour: 22)
        let history = StreakHistory(weeklyTarget: 1, workouts: [sundayNight])

        let summary = WeeklyStreak(calendar: losAngeles).summary(of: history, now: try losAngeles.at(2026, 12, 16))

        #expect(summary.weeks == 1)
        #expect(summary.daysThisWeek == 0)
    }

    @Test("No workouts means no streak")
    func emptyHistory() throws {
        let summary = WeeklyStreak(calendar: calendar).summary(
            of: StreakHistory(weeklyTarget: 3, workouts: []),
            now: try now()
        )

        #expect(summary == StreakSummary(weeks: 0, daysThisWeek: 0, targetThisWeek: 3))
    }
}
