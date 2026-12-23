import Domain
import Foundation
import Testing

@testable import LoggingViewModels

/// What the next session opens with after an increase is accepted partway through a workout.
@MainActor
struct KeptIncreaseTests {
    private static let minute: TimeInterval = 60
    private static let betweenSessions: TimeInterval = 7_200
    private static let topReps = 8
    nonisolated private static let plannedSets = 3

    private let clock = MovableClock(LoggingFixture.now)
    private let fixture: LoggingFixture

    init() {
        fixture = LoggingFixture(now: { [clock] in clock.now })
    }

    private func startNextSession() async throws -> WorkoutLogModel {
        clock.advance(by: Self.betweenSessions)
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        let routine = try #require(await fixture.stores.routines().first)
        await model.start(routine)
        return model
    }

    private func check(_ sets: ArraySlice<WorkoutSet>, in model: WorkoutLogModel) async {
        for set in sets {
            clock.advance(by: Self.minute)
            await model.toggleCompletion(of: set.id)
        }
        clock.advance(by: Self.minute)
    }

    /// Starts a second session with an increase on offer, after a first at 135 lb for top reps.
    private func sessionOfferingIncrease() async throws -> WorkoutLogModel {
        _ = try await fixture.routine(sets: Self.plannedSets)
        let first = try await startNextSession()
        for set in first.setList.sets {
            await first.updateReps(of: set.id, to: Self.topReps)
            await first.updateWeight(of: set.id, to: 135)
        }
        await check(first.setList.sets[...], in: first)
        await first.finish(updatingRoutine: false)
        return try await startNextSession()
    }

    @Test(
        "An increase accepted after some or all sets are checked sets every weight next session",
        arguments: [1, plannedSets],
        [false, true]
    )
    func keepsLateIncrease(checkedFirst: Int, updatingRoutine: Bool) async throws {
        let model = try await sessionOfferingIncrease()
        await check(model.setList.sets.prefix(checkedFirst), in: model)
        await model.applyIncrease(try #require(Weight(5, .pounds)), to: try fixture.bench.id)
        await check(model.setList.sets.dropFirst(checkedFirst), in: model)
        await model.finish(updatingRoutine: updatingRoutine)

        let next = try await startNextSession()

        let raised = try #require(Weight(140, .pounds))
        #expect(next.setList.sets.map(\.weight) == Array(repeating: raised, count: Self.plannedSets))
    }

    @Test("A weight lowered after accepting the increase is what the next session opens with")
    func followsLoweredWeight() async throws {
        let model = try await sessionOfferingIncrease()
        await model.applyIncrease(try #require(Weight(5, .pounds)), to: try fixture.bench.id)
        for set in model.setList.sets { await model.updateWeight(of: set.id, to: 130) }
        await check(model.setList.sets[...], in: model)
        await model.finish(updatingRoutine: false)

        let next = try await startNextSession()

        let lowered = try #require(Weight(130, .pounds))
        #expect(next.setList.sets.map(\.weight) == Array(repeating: lowered, count: Self.plannedSets))
    }

    @Test("Renaming a routine planned heavier than last session keeps last session's weights")
    func ignoresOtherEdits() async throws {
        let model = try await sessionOfferingIncrease()
        await check(model.setList.sets[...], in: model)
        await model.finish(updatingRoutine: false)
        var routine = try #require(await fixture.stores.routines().first)
        routine.name = "Heavy Push"
        routine.exercises[0].targetWeight = Weight(155, .pounds)
        routine.revision = await fixture.dependencies.revisions.next()
        try await fixture.stores.save(routine)

        let next = try await startNextSession()

        let lifted = try #require(Weight(135, .pounds))
        #expect(next.setList.sets.map(\.weight) == Array(repeating: lifted, count: Self.plannedSets))
    }
}
