import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct SwapExerciseTests {
    private static let workingWeight = 135.0
    private let fixture = LoggingFixture()

    @Test("Alternatives share the muscle group and leave out exercises already in the workout")
    func alternativesShareMuscleGroup() async throws {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: 1))
        let bench = try fixture.bench

        let alternatives = model.alternatives(to: bench.id)

        #expect(!alternatives.isEmpty)
        #expect(alternatives.allSatisfy { $0.muscleGroup == bench.muscleGroup && $0.id != bench.id })
    }

    @Test("Swapping moves the sets still to do, keeps checked-off ones and drops unchecked warm-ups")
    func swapMovesPendingSets() async throws {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: 3))
        let bench = try fixture.bench
        let first = try #require(model.setList.sets.first)
        await model.updateWeight(of: first.id, to: Self.workingWeight)
        await model.addWarmUps(to: bench.id)
        await model.toggleCompletion(of: first.id)
        #expect(model.setList.sets.contains { $0.kind == .warmUp })
        let replacement = try #require(model.alternatives(to: bench.id).first)

        await model.swap(bench.id, for: replacement)

        let sets = model.setList.sets
        #expect(sets.allSatisfy { $0.kind == .working })
        #expect(sets.filter { $0.exerciseID == bench.id }.map(\.id) == [first.id])
        #expect(sets.filter { $0.exerciseID == replacement.id }.count == 2)
        #expect(sets.map(\.position) == Array(sets.indices))
        let workoutID = try #require(model.workout?.id)
        #expect(await fixture.stores.sets(inWorkout: workoutID) == sets)
        #expect(model.name(of: replacement.id) == replacement.name)
    }
}
