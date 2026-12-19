import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct WeightIncreaseFlowTests {
    private let fixture = LoggingFixture()

    /// Finishes two sets of eight at `pounds`, the top of the fixture's range, and starts again.
    private func secondSession(pounds: Double = 135) async throws -> WorkoutLogModel {
        let first = WorkoutLogModel(dependencies: fixture.dependencies)
        await first.start(try await fixture.routine(sets: 2))
        for set in first.setList.sets {
            await first.updateReps(of: set.id, to: 8)
            await first.updateWeight(of: set.id, to: pounds)
            await first.toggleCompletion(of: set.id)
        }
        await first.finish(updatingRoutine: false)
        let routine = try #require(await fixture.stores.routines().first)
        let second = WorkoutLogModel(dependencies: fixture.dependencies)
        await second.start(routine)
        return second
    }

    @Test("Reaching the top of the range offers an increase with 5 lb preselected for bench")
    func offersIncrease() async throws {
        let model = try await secondSession()

        let increase = model.increases[try fixture.bench.id]
        #expect(increase?.current == Weight(135, .pounds))
        #expect(increase?.suggested == Weight(5, .pounds))
    }

    @Test("Applying raises the sets still to do and the routine's planned weight")
    func applyRaises() async throws {
        let model = try await secondSession()
        let bench = try fixture.bench.id
        let step = try #require(Weight(10, .pounds))

        await model.applyIncrease(step, to: bench)

        let raised = try #require(Weight(145, .pounds))
        #expect(model.setList.sets.map(\.weight) == [raised, raised])
        #expect(await fixture.stores.routines().first?.exercises.first?.targetWeight == raised)
        #expect(model.increases[bench] == nil)
    }

    @Test("Dismissing keeps every weight as it was")
    func dismissKeeps() async throws {
        let model = try await secondSession()
        let bench = try fixture.bench.id

        model.dismissIncrease(for: bench)

        let kept = try #require(Weight(135, .pounds))
        #expect(model.increases[bench] == nil)
        #expect(model.setList.sets.map(\.weight) == [kept, kept])
        #expect(await fixture.stores.routines().first?.exercises.first?.targetWeight == nil)
    }

    @Test("Unweighted sets at the top of the range suggest a harder variation until dismissed")
    func suggestsHarderVariation() async throws {
        let model = try await secondSession(pounds: 0)
        let bench = try fixture.bench.id

        #expect(model.harderVariations.contains(bench))
        #expect(model.increases[bench] == nil)
        model.dismissHarderVariation(for: bench)
        #expect(!model.harderVariations.contains(bench))
    }
}
