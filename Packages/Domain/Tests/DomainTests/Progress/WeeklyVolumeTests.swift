import Domain
import Foundation
import Testing

struct WeeklyVolumeTests {
    private static let monday = 2
    private let calendar = Calendar.gregorian(firstWeekday: monday)

    private func workout(_ id: UInt8, at date: Date, deleted: Bool = false) throws -> Workout {
        Workout(
            id: Fixture.id(id),
            startedAt: date,
            endedAt: date,
            deletedAt: deleted ? date : nil,
            revision: try Fixture.timestamp()
        )
    }

    private func set(_ id: UInt8, in workout: Workout, kind: SetKind = .working) throws -> WorkoutSet {
        var set = try Fixture.set(
            reps: 5,
            kilograms: 100,
            kind: kind,
            id: Fixture.id(id),
            completedAt: workout.startedAt
        )
        set.workoutID = workout.id
        return set
    }

    @Test("Weeks run oldest first and count completed working sets of live workouts")
    func sumsByWeek() throws {
        let thisWeek = try workout(1, at: calendar.at(2026, 12, 14))
        let lastWeek = try workout(2, at: calendar.at(2026, 12, 11, hour: 23, minute: 30))
        let tooOld = try workout(3, at: calendar.at(2026, 11, 2))
        let deleted = try workout(4, at: calendar.at(2026, 12, 15), deleted: true)
        let sets = [
            try set(10, in: thisWeek), try set(11, in: thisWeek, kind: .warmUp), try set(12, in: lastWeek),
            try set(13, in: lastWeek), try set(14, in: tooOld), try set(15, in: deleted),
        ]

        let weeks = WeekVolume.weeks(
            3,
            of: (workouts: [thisWeek, lastWeek, tooOld, deleted], sets: sets),
            now: try calendar.at(2026, 12, 16),
            calendar: calendar
        )

        #expect(
            weeks.map(\.start) == [
                try calendar.at(2026, 11, 30, hour: 0), try calendar.at(2026, 12, 7, hour: 0),
                try calendar.at(2026, 12, 14, hour: 0),
            ]
        )
        #expect(weeks.map(\.grams) == [0, 1_000_000, 500_000])
    }
}
