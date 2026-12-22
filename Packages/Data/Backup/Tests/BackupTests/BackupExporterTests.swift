import Domain
import DomainTestDoubles
import Foundation
import Testing

@testable import Backup

struct BackupExporterTests {
    // Saturday 19 Dec 2026, 09:30:00.250 UTC: the fraction checks set times keep their order.
    private static let nowSeconds: TimeInterval = 1_797_672_600.25
    private static let workoutMinutes: TimeInterval = 3_000
    private static let revisionText = "000000000000001-000000000-00000000-0000-0000-0000-000000000001"
    private let now = Date(timeIntervalSince1970: nowSeconds)
    private let ids = SequentialIDs()

    private func export(_ stores: InMemoryStores) async throws -> BackupRecords {
        let exporter = BackupExporter(
            stores: BackupStores(profiles: stores, exercises: stores, routines: stores, logged: (stores, stores)),
            now: { [now] in now },
            timeZone: .gmt
        )
        return try BackupRecords.decoder.decode(BackupRecords.self, from: try await exporter.exportAll())
    }

    @Test("An empty install exports a valid file with nothing in it")
    func emptyStore() async throws {
        let records = try await export(InMemoryStores())

        #expect(records.version == BackupRecords.currentVersion)
        #expect(records.exportedAt == now)
        #expect(records.profile == nil)
        #expect(records.exercises.isEmpty && records.routines.isEmpty && records.workouts.isEmpty)
    }

    @Test("Every workout is exported with its sets, the one in progress first")
    func workouts() async throws {
        let revision = try #require(HybridTimestamp(encoded: Self.revisionText))
        let stores = InMemoryStores()
        let started = now.addingTimeInterval(-Self.workoutMinutes)
        let finished = Workout(
            id: ids.make(),
            startedAt: started,
            endedAt: now,
            note: "Felt strong",
            revision: revision
        )
        let current = Workout(id: ids.make(), startedAt: now, revision: revision)
        let set = WorkoutSet(
            id: ids.make(),
            workoutID: finished.id,
            exerciseID: ids.make(),
            position: 0,
            reps: 5,
            weight: try #require(Weight(grams: 100_000)),
            rpe: 8.5,
            completedAt: now,
            revision: revision
        )
        try await stores.save(finished, sets: [set])
        try await stores.save(current, sets: [])

        let workouts = try await export(stores).workouts

        #expect(workouts.map(\.id) == [current.id, finished.id])
        #expect(workouts.last?.note == "Felt strong")
        #expect(workouts.last?.sets == [SetRecord(set)])
    }
}
