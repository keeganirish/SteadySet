import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct RecordTests {
    private static let earlierSeconds: TimeInterval = -86_000
    private static let pastKilograms = 100.0
    private static let heavierKilograms = 105.0
    private let fixture = LoggingFixture()

    /// A finished bench workout yesterday of one set of 5 at 100 kg.
    private func storePastBench() async throws {
        let earlier = LoggingFixture.now.addingTimeInterval(Self.earlierSeconds)
        let revision = await fixture.dependencies.revisions.next()
        let past = Workout(id: fixture.ids.make(), startedAt: earlier, endedAt: earlier, revision: revision)
        let set = WorkoutSet(
            id: fixture.ids.make(),
            workoutID: past.id,
            exerciseID: try fixture.bench.id,
            position: 0,
            reps: 5,
            weight: try #require(Weight(Self.pastKilograms, .kilograms)),
            completedAt: earlier,
            revision: revision
        )
        try await fixture.stores.save(past, sets: [set])
    }

    /// Starts the bench routine, logs the first set at `kilograms` for 5 and checks it off.
    private func checkFirstSet(at kilograms: Double) async throws -> (WorkoutLogModel, UUID) {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: 2))
        let set = try #require(model.setList.sets.first)
        let weight = try #require(Weight(kilograms, .kilograms))
        await model.updateWeight(of: set.id, to: weight.value(in: .pounds))
        await model.updateReps(of: set.id, to: 5)
        await model.toggleCompletion(of: set.id)
        return (model, set.id)
    }

    @Test("A checked set heavier than any earlier workout's is a record")
    func heavierSetIsRecord() async throws {
        try await storePastBench()
        let (model, id) = try await checkFirstSet(at: Self.heavierKilograms)

        let set = try #require(model.setList.sets.first { $0.id == id })
        #expect(model.isRecord(set))
    }

    @Test("Matching the earlier best, or the first workout of an exercise, isn't a record")
    func noRecord() async throws {
        let (firstTime, firstID) = try await checkFirstSet(at: Self.heavierKilograms)
        #expect(!firstTime.isRecord(try #require(firstTime.setList.sets.first { $0.id == firstID })))
        await firstTime.discard()

        try await storePastBench()
        let (model, id) = try await checkFirstSet(at: Self.pastKilograms)
        #expect(!model.isRecord(try #require(model.setList.sets.first { $0.id == id })))
    }
}
