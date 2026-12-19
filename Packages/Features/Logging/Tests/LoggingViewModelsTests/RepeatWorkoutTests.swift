import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct RepeatWorkoutTests {
    private let fixture = LoggingFixture()

    private func finishedWorkout() async throws -> Workout {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: 2))
        for set in model.setList.sets {
            await model.updateReps(of: set.id, to: 6)
            await model.updateNote(of: set.id, to: "Paused")
            await model.toggleCompletion(of: set.id)
        }
        let workout = try #require(model.workout)
        await model.finish(updatingRoutine: false)
        return workout
    }

    @Test("Repeating a past workout plans its sets again, unchecked and without notes")
    func repeatPlansSameSets() async throws {
        let past = try await finishedWorkout()
        let model = WorkoutLogModel(dependencies: fixture.dependencies)

        await model.start(repeating: past)

        let workout = try #require(model.workout)
        #expect(workout.id != past.id)
        #expect(workout.routineID == past.routineID)
        let sets = model.setList.sets
        #expect(sets.map(\.reps) == [6, 6])
        #expect(sets.allSatisfy { $0.completedAt == nil && $0.note == nil && $0.workoutID == workout.id })
        #expect(await fixture.stores.sets(inWorkout: workout.id).count == 2)
    }

    @Test("Repeating while a workout is in progress changes nothing")
    func repeatIsIgnoredWhileActive() async throws {
        let past = try await finishedWorkout()
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(nil)
        let current = model.workout

        await model.start(repeating: past)

        #expect(model.workout == current)
    }
}
