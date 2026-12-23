import Domain
import Foundation
import Testing

struct DailyStreakTests {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    private static let nowSeconds: TimeInterval = 1_797_422_400
    private static let monday = 2
    private let now = Date(timeIntervalSince1970: nowSeconds)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.firstWeekday = Self.monday
        return calendar
    }

    private func routine(on weekdays: Set<Weekday>) throws -> Routine {
        Routine(
            id: Fixture.id(1),
            name: "Full Body",
            exercises: [],
            weekdays: weekdays,
            revision: try Fixture.timestamp()
        )
    }

    private func workout(daysAgo: Int) throws -> Workout {
        let ended = try #require(calendar.date(byAdding: .day, value: -daysAgo, to: now))
        return Workout(
            id: Fixture.id(UInt8(10 + daysAgo)),
            routineID: Fixture.id(1),
            startedAt: ended,
            endedAt: ended,
            revision: try Fixture.timestamp()
        )
    }

    private func streak(
        _ weekdays: Set<Weekday>,
        trainedDaysAgo: [Int],
        pastSchedules: [PastSchedule] = []
    ) throws -> DailyStreak {
        DailyStreak(
            routines: [try routine(on: weekdays)],
            pastSchedules: pastSchedules,
            workouts: try trainedDaysAgo.map(workout(daysAgo:)),
            active: nil,
            calendar: calendar
        )
    }

    @Test("Done workout days and rest days both count, back to the first workout")
    func countsWorkoutsAndRest() throws {
        // Monday, Wednesday, Friday plan; trained last Friday and this Monday; today is Wednesday.
        let streak = try streak([.monday, .wednesday, .friday], trainedDaysAgo: [5, 2])

        // Fri, Sat, Sun, Mon, Tue count; today is due and doesn't break it.
        #expect(streak.count(now: now) == 5)
        #expect(streak.status(of: now, now: now) == .due)
    }

    @Test("A missed workout day ends the streak")
    func missedDayBreaks() throws {
        // Trained last Wednesday and Friday, skipped Monday.
        let streak = try streak([.monday, .wednesday, .friday], trainedDaysAgo: [7, 5])

        // Only Tuesday, the rest day after the miss, counts.
        #expect(streak.count(now: now) == 1)
    }

    @Test("Today's workout, once done, counts straight away")
    func todayCounts() throws {
        let streak = try streak([.monday, .wednesday, .friday], trainedDaysAgo: [2, 0])

        #expect(streak.count(now: now) == 3)
    }

    @Test("No workout yet means no streak, even on a rest day")
    func emptyHistory() throws {
        #expect(try streak([.monday], trainedDaysAgo: []).count(now: now) == 0)
    }

    @Test("Without a schedule, every day is a workout day")
    func unscheduledIsDaily() throws {
        let streak = try streak([], trainedDaysAgo: [3, 1])

        #expect(streak.count(now: now) == 1)
    }

    private func past(_ weekdays: Set<Weekday>, endedDaysAgo days: Int) throws -> PastSchedule {
        var clock = HybridLogicalClock(node: Fixture.id(1))
        let ended = try #require(calendar.date(byAdding: .day, value: -days, to: now))
        return PastSchedule(weekdays: weekdays, endedAt: ended, utcOffsetSeconds: 0, revision: clock.tick(now: ended))
    }

    @Test("Adding workout days keeps the streak earned under the old ones")
    func keepsStreakWhenAddingDays() throws {
        let days: Set<Weekday> = [.monday, .tuesday, .wednesday, .saturday]

        // Monday, Wednesday, Friday until today; now Tuesday and Saturday too.
        let kept = try streak(
            days,
            trainedDaysAgo: [5, 2],
            pastSchedules: [try past([.monday, .wednesday, .friday], endedDaysAgo: 0)]
        )

        #expect(kept.count(now: now) == 5)
        #expect(try streak(days, trainedDaysAgo: [5, 2]).count(now: now) == 0)
    }

    @Test("Each day follows the schedule in effect then, with the new one from the day of the change")
    func judgesEachDayByItsSchedule() throws {
        let streak = try streak(
            Set(Weekday.allCases),
            trainedDaysAgo: [7],
            pastSchedules: [try past([.wednesday], endedDaysAgo: 4), try past([.monday], endedDaysAgo: 2)]
        )
        let statuses = try (1...6).map { offset in
            let day = try #require(calendar.date(byAdding: .day, value: -offset, to: now))
            return streak.status(of: day, now: now)
        }

        // Tuesday and Monday are daily; Sunday and Saturday want Monday; Friday and Thursday, Wednesday.
        #expect(statuses == [.missed, .missed, .rest, .rest, .rest, .rest])
    }

    @Test("The week view runs Monday to Sunday with each day's status")
    func weekView() throws {
        let streak = try streak([.monday, .wednesday, .friday], trainedDaysAgo: [2])

        #expect(streak.week(containing: now).map(\.status) == [.trained, .rest, .due, .rest, .planned, .rest, .rest])
    }

    @Test("Days before the first workout aren't missed", arguments: [Set<Weekday>(), [.monday, .wednesday]])
    func startsWithFirstWorkout(days: Set<Weekday>) throws {
        let monday = try #require(calendar.date(byAdding: .day, value: -2, to: now))

        #expect(try streak(days, trainedDaysAgo: []).status(of: monday, now: now) == .rest)
        #expect(try streak(days, trainedDaysAgo: [3]).status(of: monday, now: now) == .missed)
    }

    /// Trains every day for `days` days from `first`, then counts at the last workout.
    private func countDaily(days: Int, from first: Date, calendar: Calendar) throws -> Int {
        let workouts = try (0..<days).map { offset in
            let ended = try #require(calendar.date(byAdding: .day, value: offset, to: first))
            return Workout(
                id: Fixture.id(UInt8(offset + 1)),
                routineID: Fixture.id(1),
                startedAt: ended,
                endedAt: ended,
                revision: try Fixture.timestamp()
            )
        }
        let last = try #require(workouts.last?.startedAt)
        let streak = DailyStreak(
            routines: [try routine(on: Set(Weekday.allCases))],
            pastSchedules: [],
            workouts: workouts,
            active: nil,
            calendar: calendar
        )
        return streak.count(now: last)
    }

    @Test("A daily plan counts one per day across the autumn clock change")
    func countsAcrossDaylightSaving() throws {
        let newYork = Calendar.gregorian(firstWeekday: 1, timeZone: "America/New_York")
        // 30 October to 3 November 2026, late evening; clocks fall back on 1 November.
        let first = try newYork.at(2026, 10, 30, hour: 23, minute: 30)

        #expect(try countDaily(days: 5, from: first, calendar: newYork) == 5)
    }

    @Test("A daily plan counts one per day across the year end, with weeks starting Monday")
    func countsAcrossYearEnd() throws {
        let london = Calendar.gregorian(firstWeekday: 2, timeZone: "Europe/London")
        let first = try london.at(2026, 12, 29)

        #expect(try countDaily(days: 5, from: first, calendar: london) == 5)
    }
}
