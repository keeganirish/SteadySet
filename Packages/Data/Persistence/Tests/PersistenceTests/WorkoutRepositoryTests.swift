import Domain
import Foundation
import SwiftData
import Testing

@testable import Persistence

final class WorkoutRepositoryTests {
    private let start = Date(timeIntervalSince1970: 1_797_000_000)
    // A model context doesn't keep its container alive, so the test owns the container and
    // reaches the store through it.
    private let container: ModelContainer
    private var repository: WorkoutRepository { WorkoutRepository(modelContainer: container) }
    private var clock = HybridLogicalClock(node: StoreFixture.id(99))

    init() throws {
        container = try PersistentStore.makeContainer(at: .inMemory)
    }

    private func workout(endedAt: Date? = nil) -> Workout {
        Workout(id: StoreFixture.workoutID, startedAt: start, endedAt: endedAt, revision: clock.tick(now: start))
    }

    private func set(
        _ id: UInt8,
        position: Int,
        reps: Int = 5,
        workoutID: UUID = StoreFixture.workoutID
    ) throws -> WorkoutSet {
        WorkoutSet(
            id: StoreFixture.id(id),
            workoutID: workoutID,
            exerciseID: StoreFixture.exerciseID,
            position: position,
            reps: reps,
            weight: try #require(Weight(grams: 100_000)),
            revision: clock.tick(now: start)
        )
    }

    @Test("Sets come back in logging order")
    func setsInPositionOrder() async throws {
        let sets = [try set(1, position: 2), try set(2, position: 0), try set(3, position: 1)]

        try await repository.save(workout(), sets: sets)

        let stored = try await repository.sets(inWorkout: StoreFixture.workoutID)
        #expect(stored.map(\.position) == [0, 1, 2])
    }

    @Test("A soft-deleted set is hidden from every query")
    func softDeletedSetIsHidden() async throws {
        var deleted = try set(1, position: 0)
        try await repository.save(workout(), sets: [deleted, try set(2, position: 1)])

        deleted.deletedAt = start
        deleted.revision = clock.tick(now: start)
        try await repository.save(deleted)

        #expect(try await repository.sets(inWorkout: StoreFixture.workoutID).map(\.id) == [StoreFixture.id(2)])
        #expect(try await repository.sets(ofExercise: StoreFixture.exerciseID).map(\.id) == [StoreFixture.id(2)])
    }

    @Test("A stale revision never overwrites a newer edit")
    func staleRevisionIsIgnored() async throws {
        let original = try set(1, position: 0, reps: 5)
        var edited = original
        edited.reps = 8
        edited.revision = clock.tick(now: start)
        try await repository.save(workout(), sets: [edited])

        try await repository.save(original)

        #expect(try await repository.sets(inWorkout: StoreFixture.workoutID).first?.reps == 8)
    }

    @Test("Saving the same set again updates it instead of duplicating it")
    func resaveUpdates() async throws {
        var logged = try set(1, position: 0, reps: 5)
        try await repository.save(workout(), sets: [logged])

        logged.reps = 6
        logged.revision = clock.tick(now: start)
        try await repository.save(logged)

        let stored = try await repository.sets(inWorkout: StoreFixture.workoutID)
        #expect(stored.map(\.reps) == [6])
    }

    @Test("An invalid set rolls back the whole workout save")
    func invalidSetRollsBack() async throws {
        let invalid = try set(2, position: 1, reps: -1)

        await #expect(throws: PersistenceError.invalid(ValidationError(field: .reps))) {
            try await repository.save(workout(), sets: [try set(1, position: 0), invalid])
        }

        #expect(try await repository.unfinishedWorkout() == nil)
        #expect(try await repository.sets(inWorkout: StoreFixture.workoutID).isEmpty)
    }

    @Test("An unfinished workout is found for restore; a finished one isn't")
    func unfinishedWorkout() async throws {
        let open = workout()
        try await repository.save(open, sets: [])
        #expect(try await repository.unfinishedWorkout() == open)

        try await repository.save(workout(endedAt: start.addingTimeInterval(3_600)), sets: [])

        #expect(try await repository.unfinishedWorkout() == nil)
    }

    @Test("History lists finished workouts newest first and leaves out deleted ones")
    func finishedWorkoutsNewestFirst() async throws {
        let later = start.addingTimeInterval(3_600)
        let older = Workout(id: StoreFixture.id(40), startedAt: start, endedAt: later, revision: clock.tick(now: start))
        let newer = Workout(id: StoreFixture.id(41), startedAt: later, endedAt: later, revision: clock.tick(now: start))
        var deleted = Workout(
            id: StoreFixture.id(42),
            startedAt: later,
            endedAt: later,
            revision: clock.tick(now: start)
        )
        deleted.deletedAt = later
        for workout in [older, newer, deleted, workout()] {
            try await repository.save(workout, sets: [])
        }

        let history = try await repository.finishedWorkouts()

        #expect(history.map(\.id) == [newer.id, older.id])
    }

    @Test("Sets grouped by workout keep logging order and leave out deleted sets and workouts")
    func setsGroupedByWorkout() async throws {
        let other = Workout(id: StoreFixture.id(40), startedAt: start, endedAt: start, revision: clock.tick(now: start))
        var removed = try set(3, position: 2)
        removed.deletedAt = start
        try await repository.save(workout(), sets: [try set(1, position: 1), try set(2, position: 0), removed])
        try await repository.save(other, sets: [try set(4, position: 0, workoutID: other.id)])

        #expect(
            try await repository.setsByWorkout().mapValues { $0.map(\.id) } == [
                StoreFixture.workoutID: [StoreFixture.id(2), StoreFixture.id(1)],
                other.id: [StoreFixture.id(4)],
            ]
        )

        var deleted = other
        deleted.deletedAt = start
        deleted.revision = clock.tick(now: start)
        try await repository.save(deleted, sets: [])

        #expect(try await Array(repository.setsByWorkout().keys) == [StoreFixture.workoutID])
    }

    @Test("Sets of a deleted workout don't count towards an exercise's history")
    func deletedWorkoutHidesSets() async throws {
        var deleted = workout(endedAt: start)
        try await repository.save(deleted, sets: [try set(1, position: 0)])

        deleted.deletedAt = start
        deleted.revision = clock.tick(now: start)
        try await repository.save(deleted, sets: [])

        #expect(try await repository.sets(ofExercise: StoreFixture.exerciseID).isEmpty)
    }
}
