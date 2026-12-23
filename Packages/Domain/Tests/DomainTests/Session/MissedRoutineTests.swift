import Domain
import Foundation
import Testing

struct MissedRoutineTests {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    private static let nowSeconds: TimeInterval = 1_797_422_400
    private let now = Date(timeIntervalSince1970: nowSeconds)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func routine(_ byte: UInt8, on weekdays: Set<Weekday>) throws -> Routine {
        Routine(
            id: Fixture.id(byte),
            name: "\(byte)",
            exercises: [],
            weekdays: weekdays,
            revision: try Fixture.timestamp()
        )
    }

    private func workout(daysAgo: Int) throws -> Workout {
        let ended = try #require(calendar.date(byAdding: .day, value: -daysAgo, to: now))
        return Workout(
            id: Fixture.id(UInt8(100 + daysAgo)),
            startedAt: ended,
            endedAt: ended,
            revision: try Fixture.timestamp()
        )
    }

    private func missed(
        _ routines: [Routine],
        trainedDaysAgo: [Int],
        pastSchedules: [PastSchedule] = []
    ) throws -> (routine: Routine, day: Date)? {
        Routine.missed(
            from: (routines, pastSchedules),
            after: try trainedDaysAgo.map(workout(daysAgo:)),
            now: now,
            calendar: calendar
        )
    }

    @Test("Monday's routine skipped is offered on Wednesday, a rest day in between")
    func offersMissedRoutine() throws {
        let push = try routine(1, on: [.monday])

        let missed = try missed([push], trainedDaysAgo: [7])

        #expect(missed?.routine.id == push.id)
        #expect(missed?.day == calendar.date(byAdding: .day, value: -2, to: calendar.startOfDay(for: now)))
    }

    @Test("A workout since the missed day means nothing is offered")
    func workoutSinceClears() throws {
        #expect(try missed([try routine(1, on: [.monday])], trainedDaysAgo: [7, 1]) == nil)
    }

    @Test("A day added to the plan today isn't offered as missed for last week")
    func ignoresDaysNotPlannedThen() throws {
        var clock = HybridLogicalClock(node: Fixture.id(1))
        let past = PastSchedule(weekdays: [.friday], endedAt: now, utcOffsetSeconds: 0, revision: clock.tick(now: now))
        let push = try routine(1, on: [.monday])

        #expect(try missed([push], trainedDaysAgo: [5], pastSchedules: [past]) == nil)
        #expect(try missed([push], trainedDaysAgo: [5]) != nil)
    }

    @Test("The missed day done means nothing is offered")
    func doneDayClears() throws {
        #expect(try missed([try routine(1, on: [.monday])], trainedDaysAgo: [2]) == nil)
    }

    @Test("Nothing is offered before the first workout or when the routine is due today anyway")
    func firstWorkoutAndToday() throws {
        #expect(try missed([try routine(1, on: [.monday])], trainedDaysAgo: []) == nil)
        #expect(try missed([try routine(1, on: [.monday, .wednesday])], trainedDaysAgo: [7]) == nil)
    }
}
