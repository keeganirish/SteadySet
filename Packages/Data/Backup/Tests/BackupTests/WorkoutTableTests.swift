import Domain
import DomainTestDoubles
import Foundation
import Testing

@testable import Backup

struct WorkoutTableTests {
    // Saturday 19 Dec 2026, 09:30 UTC.
    private static let nowSeconds: TimeInterval = 1_797_672_600
    private static let revisionText = "000000000000001-000000000-00000000-0000-0000-0000-000000000001"
    private static let easternOffset = -5 * 3_600
    private static let benchGrams = 100_000
    private let now = Date(timeIntervalSince1970: nowSeconds)
    private let ids = SequentialIDs()

    @Test("Fields with separators or quotes are quoted, and formula starts are defused")
    func escapesFields() {
        #expect(WorkoutTable.field("Bench") == "Bench")
        #expect(WorkoutTable.field("Slow, paused") == "\"Slow, paused\"")
        #expect(WorkoutTable.field("Said \"easy\"") == "\"Said \"\"easy\"\"\"")
        #expect(WorkoutTable.field("=1+1") == "'=1+1")
        #expect(WorkoutTable.field("-2, hard") == "\"'-2, hard\"")
    }

    @Test("Each set of a finished workout is one row under the header, in the person's unit")
    func exportsRows() async throws {
        let revision = try #require(HybridTimestamp(encoded: Self.revisionText))
        let bench = try #require(ExerciseLibrary.exercises.first)
        let stores = InMemoryStores()
        let workout = Workout(id: ids.make(), startedAt: now, endedAt: now, revision: revision)
        let set = WorkoutSet(
            id: ids.make(),
            workoutID: workout.id,
            exerciseID: bench.id,
            position: 0,
            reps: 5,
            weight: try #require(Weight(grams: Self.benchGrams)),
            rpe: 8.5,
            note: "Paused, 1 count",
            completedAt: now,
            revision: revision
        )
        try await stores.save(workout, sets: [set])
        try await stores.save(Workout(id: ids.make(), startedAt: now, revision: revision), sets: [])
        let exporter = BackupExporter(
            stores: BackupStores(profiles: stores, exercises: stores, routines: stores, logged: (stores, stores)),
            now: { [now] in now },
            timeZone: try #require(TimeZone(secondsFromGMT: Self.easternOffset))
        )

        let text = try #require(String(bytes: try await exporter.exportWorkoutTable(), encoding: .utf8))

        let lines = text.split(separator: "\r\n").map(String.init)
        #expect(lines.count == 2)
        #expect(lines.first == WorkoutTable.header.joined(separator: ","))
        #expect(lines.last == "2026-12-19T04:30:00-05:00,,\(bench.name),working,220.46,lb,5,8.5,\"Paused, 1 count\"")
    }
}
