import Domain
import Foundation
import Testing

struct ExerciseSessionTests {
    private static let day: TimeInterval = 86_000
    private let start = Date(timeIntervalSince1970: 1_797_000_000)

    private func workout(_ id: UInt8, daysLater: Double, finished: Bool = true, deleted: Bool = false) throws -> Workout
    {
        let date = start.addingTimeInterval(daysLater * Self.day)
        return Workout(
            id: Fixture.id(id),
            startedAt: date,
            endedAt: finished ? date : nil,
            deletedAt: deleted ? date : nil,
            revision: try Fixture.timestamp()
        )
    }

    private func set(
        _ id: UInt8,
        in workout: Workout,
        reps: Int = 5,
        kilograms: Double = 100,
        kind: SetKind = .working
    ) throws -> WorkoutSet {
        var set = try Fixture.set(reps: reps, kilograms: kilograms, kind: kind, id: Fixture.id(id))
        set.workoutID = workout.id
        set.completedAt = workout.startedAt
        return set
    }

    @Test("Each finished workout becomes one session, oldest first, from its checked-off working sets")
    func summarisesWorkouts() throws {
        let second = try workout(1, daysLater: 1)
        let first = try workout(2, daysLater: 0)
        let sets = [
            try set(10, in: second, reps: 3, kilograms: 110),
            try set(11, in: second, reps: 8, kilograms: 90),
            try set(12, in: second, reps: 10, kilograms: 40, kind: .warmUp),
            try set(13, in: first),
        ]

        let sessions = ExerciseSession.history(of: Fixture.exerciseID, in: ([second, first], sets))

        #expect(sessions.map(\.date) == [first.startedAt, second.startedAt])
        let latest = try #require(sessions.last)
        #expect(latest.topWeight == Weight(110, .kilograms))
        #expect(latest.reps == 11)
        #expect(latest.volumeInGrams == 110_000 * 3 + 90_000 * 8)
        #expect(latest.volume(in: .kilograms) == 110 * 3 + 90 * 8)
        #expect(latest.estimatedOneRepMax == Weight(grams: 121_000))
    }

    @Test("Unfinished or deleted workouts, unchecked sets and other exercises are left out")
    func skipsWhatDoesntCount() throws {
        let unfinished = try workout(1, daysLater: 0, finished: false)
        let deleted = try workout(2, daysLater: 1, deleted: true)
        let kept = try workout(3, daysLater: 2)
        var unchecked = try set(12, in: kept)
        unchecked.completedAt = nil
        var other = try set(13, in: kept)
        other.exerciseID = Fixture.id(99)
        let sets = [try set(10, in: unfinished), try set(11, in: deleted), unchecked, other]

        #expect(ExerciseSession.history(of: Fixture.exerciseID, in: ([unfinished, deleted, kept], sets)).isEmpty)
    }
}
