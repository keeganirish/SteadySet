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

    private func streak(_ weekdays: Set<Weekday>, trainedDaysAgo: [Int]) throws -> DailyStreak {
        DailyStreak(
            routines: [try routine(on: weekdays)],
            workouts: try trainedDaysAgo.map(workout(daysAgo:)),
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

    @Test("The week view runs Monday to Sunday with each day's status")
    func weekView() throws {
        let streak = try streak([.monday, .wednesday, .friday], trainedDaysAgo: [2])

        #expect(streak.week(containing: now).map(\.status) == [.trained, .rest, .due, .rest, .planned, .rest, .rest])
    }
}
