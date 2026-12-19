import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct FinishWorkoutTests {
    private let fixture = LoggingFixture()

    private func loggedOneOfTwoSets() async throws -> WorkoutLogModel {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: 2))
        let set = try #require(model.setList.sets.first)
        await model.updateReps(of: set.id, to: 7)
        await model.toggleCompletion(of: set.id)
        return model
    }

    @Test("Finishing keeps only checked-off sets and ends the session")
    func finishKeepsDoneSets() async throws {
        let model = try await loggedOneOfTwoSets()
        let workoutID = try #require(model.workout?.id)

        await model.finish(updatingRoutine: false)

        #expect(!model.isActive)
        #expect(await fixture.stores.finishedWorkouts().map(\.id) == [workoutID])
        #expect(await fixture.stores.sets(inWorkout: workoutID).map(\.reps) == [7])
        #expect(await fixture.stores.routines().first?.exercises.first?.targetSets == 2)
        #expect(await fixture.health.recorded.map(\.id) == [workoutID])
    }

    @Test("Finishing shows a recap of the checked-off sets until it's closed")
    func finishShowsRecap() async throws {
        let model = try await loggedOneOfTwoSets()
        let workoutID = try #require(model.workout?.id)

        await model.finish(updatingRoutine: false)

        let recap = try #require(model.recap)
        let done = await fixture.stores.sets(inWorkout: workoutID)
        #expect(recap.id == workoutID)
        #expect(recap.routineName == "Push")
        #expect(recap.sets == 1)
        #expect(recap.volumeInGrams == done.map(\.volumeInGrams).reduce(0, +))
        #expect(recap.volume == recap.unit.amount(ofGrams: recap.volumeInGrams))
        #expect(recap.records == 0)
        #expect(recap.duration == .zero)
    }

    @Test("Save and update routine sets its targets to what was done and keeps the rep range")
    func finishUpdatesRoutine() async throws {
        let model = try await loggedOneOfTwoSets()

        await model.finish(updatingRoutine: true)

        let entry = try #require(await fixture.stores.routines().first?.exercises.first)
        #expect(entry.targetSets == 1)
        #expect(entry.repRange == 5...8)
    }

    @Test("A finish that can't be saved keeps the workout open")
    func failedFinishKeepsWorkout() async throws {
        let model = try await loggedOneOfTwoSets()
        await fixture.stores.setFailsWrites(true)

        await model.finish(updatingRoutine: false)

        #expect(model.isActive)
        #expect(model.failure == .saveFailed)
        #expect(await fixture.health.recorded.isEmpty)
    }

    @Test("Discarding hides the workout everywhere")
    func discardHides() async throws {
        let model = try await loggedOneOfTwoSets()

        await model.discard()

        #expect(!model.isActive)
        #expect(await fixture.stores.unfinishedWorkout() == nil)
        #expect(await fixture.stores.finishedWorkouts().isEmpty)
        #expect(await fixture.stores.sets(ofExercise: try fixture.bench.id).isEmpty)
        #expect(await fixture.health.recorded.isEmpty)
    }

    @Test("Last session's values are shown beside the matching set")
    func showsLastTime() async throws {
        let first = WorkoutLogModel(dependencies: fixture.dependencies)
        await first.start(try await fixture.routine(sets: 2))
        let done = try #require(first.setList.sets.first)
        await first.updateReps(of: done.id, to: 9)
        await first.toggleCompletion(of: done.id)
        await first.finish(updatingRoutine: false)
        let routine = try #require(await fixture.stores.routines().first)

        let second = WorkoutLogModel(dependencies: fixture.dependencies)
        await second.start(routine)

        let sets = second.setList.sets
        #expect(second.lastTime(for: sets[0])?.reps == 9)
        #expect(second.lastTime(for: sets[1]) == nil)
        #expect(sets.map(\.reps) == [9, 9])
    }
}
