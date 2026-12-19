import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct AddExerciseTests {
    private static let earlierSeconds: TimeInterval = -3_600
    private let fixture = LoggingFixture()

    private func squat() throws -> Exercise {
        try #require(ExerciseLibrary.exercises.dropFirst().first)
    }

    private func started() async throws -> WorkoutLogModel {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: 2))
        return model
    }

    @Test("A first-time exercise joins the workout with one empty set, stored")
    func addsNewExercise() async throws {
        let model = try await started()
        let workout = try #require(model.workout)

        await model.addExercise(try squat())

        let added = try #require(model.setList.exercises.last)
        #expect(added.exerciseID == (try squat()).id)
        #expect(added.sets.map(\.reps) == [0])
        #expect(added.sets.map(\.weight) == [.zero])
        #expect(await fixture.stores.sets(inWorkout: workout.id) == model.setList.sets)
        #expect(model.name(of: added.exerciseID) == (try squat()).name)
    }

    @Test("An empty workout starts with no routine and no sets, and takes added exercises")
    func startsEmptyWorkout() async throws {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)

        await model.start(nil)
        let workout = try #require(model.workout)
        #expect(workout.routineID == nil && model.routine == nil && model.isActive)
        #expect(model.setList.sets.isEmpty)

        await model.addExercise(try squat())

        #expect(model.setList.exercises.map(\.exerciseID) == [try squat().id])
        #expect(await fixture.stores.unfinishedWorkout() == workout)
    }

    @Test("Last session's working sets are prefilled")
    func prefillsLastSession() async throws {
        let squat = try squat()
        let earlier = LoggingFixture.now.addingTimeInterval(Self.earlierSeconds)
        let revision = await fixture.dependencies.revisions.next()
        let past = Workout(id: fixture.ids.make(), startedAt: earlier, endedAt: earlier, revision: revision)
        let weight = try #require(Weight(100, .kilograms))
        let sets = (0..<2).map { index in
            WorkoutSet(
                id: fixture.ids.make(),
                workoutID: past.id,
                exerciseID: squat.id,
                position: index,
                reps: 5,
                weight: weight,
                completedAt: earlier,
                revision: revision
            )
        }
        try await fixture.stores.save(past, sets: sets)
        let model = try await started()

        await model.addExercise(squat)

        let added = try #require(model.setList.exercises.last)
        #expect(added.sets.map(\.reps) == [5, 5])
        #expect(added.sets.allSatisfy { $0.weight == weight && $0.completedAt == nil })
    }

    @Test("Nothing is added without a workout in progress")
    func ignoredWithoutWorkout() async throws {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)

        await model.addExercise(try squat())

        #expect(model.setList.sets.isEmpty)
    }

    @Test("Moving an exercise above another stores the new order")
    func movesExercise() async throws {
        let model = try await started()
        await model.addExercise(try squat())
        let workout = try #require(model.workout)

        await model.moveExercises(from: [1], to: 0)

        #expect(model.setList.exercises.map(\.exerciseID) == [try squat().id, try fixture.bench.id])
        #expect(await fixture.stores.sets(inWorkout: workout.id) == model.setList.sets)
    }
}
