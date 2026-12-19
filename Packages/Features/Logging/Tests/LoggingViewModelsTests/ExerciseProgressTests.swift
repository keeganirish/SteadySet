import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct ExerciseProgressTests {
    private static let weight: Double = 135
    private let fixture = LoggingFixture()

    /// Logs and finishes one workout of bench press at `weight`, checking off every set.
    private func logBench(at weight: Double) async throws -> WorkoutLogModel {
        let log = WorkoutLogModel(dependencies: fixture.dependencies)
        await log.start(try await fixture.routine(sets: 2))
        for set in log.setList.sets {
            await log.updateWeight(of: set.id, to: weight)
            await log.toggleCompletion(of: set.id)
        }
        await log.finish(updatingRoutine: false)
        return log
    }

    @Test("The chart plots each finished workout in the exercise's unit, and switches metric")
    func chartsSessions() async throws {
        let log = try await logBench(at: Self.weight)
        let progress = log.progress(of: try fixture.bench.id)

        await progress.load()

        #expect(progress.hasLoaded)
        #expect(progress.metric == .estimatedOneRepMax)
        #expect(progress.points.count == 1)
        #expect(progress.recentSessions.map(\.date) == progress.points.map(\.date))
        progress.metric = .topWeight
        let stored = try #require(Weight(Self.weight, progress.unit)).value(in: progress.unit)
        #expect(progress.points.map(\.value) == [stored])
        #expect(progress.best == stored)
        progress.metric = .reps
        let benchID = try fixture.bench.id
        let reps = await fixture.stores.sets(ofExercise: benchID).map(\.reps).reduce(0, +)
        #expect(progress.points.map(\.value) == [Double(reps)])
    }

    @Test("A bodyweight lift opens on reps, and nothing logged leaves the chart empty")
    func bodyweightAndEmpty() async throws {
        let log = try await logBench(at: 0)
        let progress = log.progress(of: try fixture.bench.id)
        await progress.load()
        #expect(progress.metric == .reps)

        let other = log.progress(of: fixture.ids.make())
        await other.load()
        #expect(other.points.isEmpty)
        #expect(other.best == nil)
        #expect(other.metric == .estimatedOneRepMax)
    }
}
