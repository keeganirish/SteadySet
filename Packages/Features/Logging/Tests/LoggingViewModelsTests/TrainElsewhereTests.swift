import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct TrainElsewhereTests {
    private let fixture = LoggingFixture()

    /// The routine done with dumbbells at a hotel.
    private func hotelVersion(of routine: Routine) async throws -> Routine {
        let dumbbells = try #require(ExerciseLibrary.exercises.first { $0.equipment == .dumbbell })
        let entry = RoutineExercise(
            id: fixture.ids.make(),
            exerciseID: dumbbells.id,
            targetSets: 2,
            repRange: 8...12
        )
        let version = Routine(
            id: fixture.ids.make(),
            name: routine.name,
            exercises: [entry],
            gymProfileID: fixture.ids.make(),
            versionOf: routine.id,
            revision: await fixture.dependencies.revisions.next()
        )
        try await fixture.stores.save(version)
        return version
    }

    @Test("Moving to another place replaces the planned sets and survives a relaunch")
    func movesWorkout() async throws {
        let routine = try await fixture.routine(sets: 3)
        let version = try await hotelVersion(of: routine)
        let log = WorkoutLogModel(dependencies: fixture.dependencies)
        await log.start(routine)

        await log.trainElsewhere(with: version)

        #expect(log.routine == version)
        #expect(log.setList.sets.map(\.exerciseID) == Array(repeating: version.exercises[0].exerciseID, count: 2))
        let relaunched = WorkoutLogModel(dependencies: fixture.dependencies)
        await relaunched.restore()
        #expect(relaunched.workout?.gymProfileID == version.gymProfileID)
        #expect(relaunched.setList.sets == log.setList.sets)
    }

    @Test("It's too late once a set is checked off, and an empty workout has no place to change")
    func unavailable() async throws {
        let routine = try await fixture.routine(sets: 1)
        let version = try await hotelVersion(of: routine)
        let log = WorkoutLogModel(dependencies: fixture.dependencies)
        await log.start(routine)
        #expect(log.canTrainElsewhere)

        await log.toggleCompletion(of: try #require(log.setList.sets.first?.id))
        #expect(!log.canTrainElsewhere)
        await log.trainElsewhere(with: version)
        #expect(log.routine == routine)

        await log.discard()
        await log.start(nil)
        #expect(!log.canTrainElsewhere)
    }

    @Test("A move that can't be saved keeps the workout as it was")
    func failedMove() async throws {
        let routine = try await fixture.routine(sets: 1)
        let version = try await hotelVersion(of: routine)
        let log = WorkoutLogModel(dependencies: fixture.dependencies)
        await log.start(routine)
        let sets = log.setList.sets
        await fixture.stores.setFailsWrites(true)

        await log.trainElsewhere(with: version)

        #expect(log.routine == routine && log.setList.sets == sets)
        #expect(log.failure == .saveFailed)
    }
}
