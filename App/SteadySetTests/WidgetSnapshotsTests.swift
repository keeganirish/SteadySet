import Domain
import DomainTestDoubles
import Foundation
import Snapshot
import Testing

struct WidgetSnapshotsTests {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    private static let now = Date(timeIntervalSince1970: 1_797_422_400)
    private static let reps = 5

    private let stores = InMemoryStores()
    private let ids = SequentialIDs()
    private let reloads = ReloadCounter()
    private let calendar: Calendar
    private let revisions: RevisionClock

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        self.calendar = calendar
        revisions = RevisionClock(resuming: nil, node: ids.make(), now: { Self.now }, persist: { _ in })
    }

    @Test("Widgets get the streak, the latest record and this week's volume in the person's unit")
    func publishesProgress() async throws {
        let bench = try #require(ExerciseLibrary.exercises.first)
        try await finishWorkout(daysAgo: 1, lifting: 100, of: bench)
        try await finishWorkout(daysAgo: 0, lifting: 110, of: bench)

        let snapshot = try #require(try await published())

        #expect(snapshot.entry(at: Self.now)?.done == 2)
        let progress = try #require(snapshot.progress)
        #expect(progress.unit == .kilograms)
        #expect(progress.record?.exercise == bench.name)
        #expect(progress.record?.weight == 110)
        // 5 reps at 100 kg and 5 at 110 kg.
        #expect(progress.weeks(endingAt: Self.now, count: 1).map(\.volume) == [1_050])
        #expect(reloads.total == 1)
    }

    @Test("A workout from months ago keeps its record but adds no weekly volume")
    func leavesOutOldVolume() async throws {
        let bench = try #require(ExerciseLibrary.exercises.first)
        try await finishWorkout(daysAgo: 101, lifting: 100, of: bench)
        try await finishWorkout(daysAgo: 100, lifting: 110, of: bench)

        let progress = try #require(try await published()?.progress)

        #expect(progress.record?.weight == 110)
        #expect(progress.weeks.allSatisfy { $0.volume == 0 })
    }

    @Test("A new install gets a snapshot without a record")
    func publishesEmpty() async throws {
        let snapshot = try #require(try await published())

        #expect(snapshot.entry(at: Self.now)?.streak == 0)
        #expect(snapshot.progress?.record == nil)
    }

    @Test("Widgets keep what they show when the snapshot can't be written")
    func keepsWidgetsOnFailure() async {
        let missing = FileManager.default.temporaryDirectory.appending(path: "missing-\(ids.make())/")

        await snapshots(in: SnapshotFile(directory: missing)).publish()

        #expect(reloads.total == 0)
    }

    /// Publishes to a new directory and reads the result back.
    private func published() async throws -> SummarySnapshot? {
        let directory = try FileManager.default.url(
            for: .itemReplacementDirectory,
            in: .userDomainMask,
            appropriateFor: FileManager.default.temporaryDirectory,
            create: true
        )
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = SnapshotFile(directory: directory)
        await snapshots(in: file).publish()
        return try file.read()
    }

    private func snapshots(in file: SnapshotFile) -> WidgetSnapshots {
        let reloads = reloads
        return WidgetSnapshots(
            sources: .init(workouts: stores, routines: stores, exercises: stores),
            unit: { .kilograms },
            file: file,
            calendar: calendar,
            now: { Self.now },
            reloadWidgets: { reloads.increment() }
        )
    }

    /// Saves a workout with one set of `exercise` at `kilograms`.
    private func finishWorkout(daysAgo: Int, lifting kilograms: Double, of exercise: Exercise) async throws {
        let ended = try #require(calendar.date(byAdding: .day, value: -daysAgo, to: Self.now))
        let workout = Workout(id: ids.make(), startedAt: ended, endedAt: ended, revision: await revisions.next())
        let set = WorkoutSet(
            id: ids.make(),
            workoutID: workout.id,
            exerciseID: exercise.id,
            position: 0,
            reps: Self.reps,
            weight: try #require(Weight(kilograms, .kilograms)),
            completedAt: ended,
            revision: await revisions.next()
        )
        try await stores.save(workout, sets: [set])
    }
}

/// Counts requests to reload the widgets.
private final class ReloadCounter: @unchecked Sendable {  // SAFETY: every access to `reloads` holds `lock`.
    private let lock = NSLock()
    private var reloads = 0

    var total: Int { lock.withLock { reloads } }

    func increment() {
        lock.withLock { reloads += 1 }
    }
}
