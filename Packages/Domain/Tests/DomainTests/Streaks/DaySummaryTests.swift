import Domain
import Foundation
import Testing

struct DaySummaryTests {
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

    private func summary(trainedDaysAgo: [Int]) throws -> DaySummary {
        let routine = Routine(
            id: Fixture.id(1),
            name: "Full Body",
            exercises: [],
            weekdays: [.monday, .wednesday, .friday],
            revision: try Fixture.timestamp()
        )
        let workouts = try trainedDaysAgo.map { daysAgo in
            let ended = try #require(calendar.date(byAdding: .day, value: -daysAgo, to: now))
            return Workout(
                id: Fixture.id(UInt8(10 + daysAgo)),
                routineID: routine.id,
                startedAt: ended,
                endedAt: ended,
                revision: try Fixture.timestamp()
            )
        }
        return DaySummary(
            routines: [routine],
            pastSchedules: [],
            workouts: workouts,
            active: nil,
            now: now,
            calendar: calendar
        )
    }

    @Test("Today's routine is next, and the ring counts this week's workout days")
    func scheduledWeek() throws {
        let summary = try summary(trainedDaysAgo: [2])

        #expect(summary.next?.day == calendar.startOfDay(for: now))
        #expect(summary.streak == 2)
        #expect(summary.weekProgress == (done: 1, planned: 3))
    }

    @Test("A workout on a rest day fills the ring without overflowing it")
    func restDayWorkout() throws {
        let summary = try summary(trainedDaysAgo: [2, 1])

        #expect(summary.weekProgress == (done: 2, planned: 4))
    }
}
