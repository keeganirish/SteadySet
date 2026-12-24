import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct HistoryModelTests {
    private let fixture = LoggingFixture()

    /// Logs and finishes one workout of `routine`, checking off every set, and returns it as stored.
    private func logWorkout(_ routine: Routine) async throws -> Workout {
        let log = WorkoutLogModel(dependencies: fixture.dependencies)
        await log.start(routine)
        for set in log.setList.sets {
            await log.toggleCompletion(of: set.id)
        }
        await log.finish(updatingRoutine: false)
        return try #require(await fixture.stores.finishedWorkouts().first)
    }

    @Test("History lists finished workouts with their routine, exercises and set count")
    func loads() async throws {
        let workout = try await logWorkout(try await fixture.routine(sets: 2))
        let history = HistoryModel(dependencies: fixture.dependencies)

        await history.load()

        let entry = try #require(history.results.first)
        #expect(entry.id == workout.id)
        #expect(entry.routineName == "Push")
        #expect(entry.exerciseNames == [try fixture.bench.name])
        #expect(entry.setCount == 2)
    }

    @Test("A longer history doesn't take more reads of the stored sets")
    func readsSetsOnce() async throws {
        let history = HistoryModel(dependencies: fixture.dependencies)
        let routine = try await fixture.routine(sets: 2)
        for _ in 0..<3 { _ = try await logWorkout(routine) }
        let readsBefore = await fixture.stores.setReads

        await history.load()

        #expect(await fixture.stores.setReads == readsBefore + 1)
        #expect(history.results.map(\.setCount) == [2, 2, 2])
    }

    @Test("A deleted routine still names its past workouts, in the list and when opened")
    func keepsDeletedRoutineName() async throws {
        var routine = try await fixture.routine(sets: 1)
        let workout = try await logWorkout(routine)
        routine.deletedAt = LoggingFixture.now
        routine.revision = await fixture.dependencies.revisions.next()
        try await fixture.stores.save(routine)
        let history = HistoryModel(dependencies: fixture.dependencies)

        await history.load()
        let editor = history.makeEditor()
        await editor.open(workout)

        #expect(await fixture.stores.routines().isEmpty)
        #expect(history.results.first?.routineName == "Push")
        #expect(editor.routine?.name == "Push")
    }

    @Test("Search matches routine or exercise names, ignoring case")
    func searches() async throws {
        _ = try await logWorkout(try await fixture.routine(sets: 1))
        let history = HistoryModel(dependencies: fixture.dependencies)
        await history.load()

        history.query = "push"
        #expect(history.results.count == 1)
        history.query = "BENCH"
        #expect(history.results.count == 1)
        history.query = "squat"
        #expect(history.results.isEmpty)
        #expect(!history.isEmpty)
    }

    @Test("Picking a calendar day narrows the list to workouts started that day")
    func filtersBySelectedDay() async throws {
        let workout = try await logWorkout(try await fixture.routine(sets: 1))
        let history = HistoryModel(dependencies: fixture.dependencies)
        await history.load()
        let hour: TimeInterval = 3_600

        history.selectedDay = DateInterval(start: workout.startedAt.addingTimeInterval(-hour), duration: hour * 2)
        #expect(history.results.map(\.id) == [workout.id])
        history.selectedDay = DateInterval(start: workout.startedAt.addingTimeInterval(hour), duration: hour)
        #expect(history.results.isEmpty)
        #expect(history.workoutDates == [workout.startedAt])
        #expect(history.now == LoggingFixture.now)
    }

    @Test("Deleting hides a workout and its Health copy; undo restores both")
    func removeAndUndo() async throws {
        let workout = try await logWorkout(try await fixture.routine(sets: 1))
        let history = HistoryModel(dependencies: fixture.dependencies)
        await history.load()

        await history.remove(workout)
        #expect(history.results.isEmpty)
        #expect(await fixture.stores.finishedWorkouts().isEmpty)
        #expect(await fixture.health.removed.map(\.id) == [workout.id])

        await history.undoRemove()
        #expect(history.results.map(\.id) == [workout.id])
        #expect(await fixture.health.recorded.map(\.id) == [workout.id, workout.id])
    }

    @Test("A past workout opened for editing saves corrections without starting a rest")
    func editsPastWorkout() async throws {
        let workout = try await logWorkout(try await fixture.routine(sets: 1))
        let editor = HistoryModel(dependencies: fixture.dependencies).makeEditor()
        await editor.open(workout)
        let set = try #require(editor.setList.sets.first)

        await editor.updateReps(of: set.id, to: 12)
        await editor.toggleCompletion(of: set.id)
        await editor.toggleCompletion(of: set.id)

        #expect(!editor.isActive)
        #expect(!editor.rest.isRunning)
        #expect(await fixture.stores.sets(inWorkout: workout.id).first?.reps == 12)
    }
}
