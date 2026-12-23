import Domain
import DomainTestDoubles
import Foundation
import Testing

@testable import Backup

struct BackupImporterTests {
    // Saturday 19 Dec 2026, 09:30 UTC.
    private static let now = Date(timeIntervalSince1970: 1_797_672_600)
    private static let older = "000000000000001-000000000-00000000-0000-0000-0000-000000000001"
    private static let newer = "000000000000002-000000000-00000000-0000-0000-0000-000000000001"
    private static let tokyoOffset = 32_400
    private let ids = SequentialIDs()

    private func backup(of stores: InMemoryStores) async throws -> Data {
        try await BackupExporter(stores: Self.stores(stores), now: { Self.now }, timeZone: .gmt).exportAll()
    }

    private func restore(_ data: Data, into stores: InMemoryStores) async throws(DataImportError) {
        try await BackupImporter(stores: Self.stores(stores), revisions: clock()).importAll(from: data)
    }

    private func clock(at now: Date = Self.now) -> RevisionClock {
        RevisionClock(resuming: nil, node: ids.make(), now: { now }, persist: { _ in })
    }

    private static func stores(_ stores: InMemoryStores) -> BackupStores {
        BackupStores(profiles: stores, exercises: stores, routines: stores, logged: (stores, stores))
    }

    private func routine(named name: String, id: UUID, revision: String) throws -> Routine {
        Routine(id: id, name: name, exercises: [], revision: try #require(HybridTimestamp(encoded: revision)))
    }

    private func profile(_ unit: WeightUnit, revision: String) throws -> UserProfile {
        UserProfile(id: ids.make(), weightUnit: unit, revision: try #require(HybridTimestamp(encoded: revision)))
    }

    private func pastSchedule(revision: HybridTimestamp) -> PastSchedule {
        PastSchedule(
            weekdays: [.monday, .friday],
            endedAt: Self.now,
            utcOffsetSeconds: Self.tokyoOffset,
            revision: revision
        )
    }

    @Test("A backup restores into an empty install, leaving out a workout still in progress")
    func roundTrip() async throws {
        let revision = try #require(HybridTimestamp(encoded: Self.older))
        let source = InMemoryStores()
        var finished = Workout(id: ids.make(), startedAt: Self.now, revision: revision)
        finished.end(at: Self.now, in: try #require(TimeZone(secondsFromGMT: Self.tokyoOffset)))
        let set = WorkoutSet(
            id: ids.make(),
            workoutID: finished.id,
            exerciseID: ids.make(),
            position: 0,
            reps: 5,
            weight: try #require(Weight(grams: 100_000)),
            revision: revision
        )
        try await source.save(finished, sets: [set])
        try await source.save(Workout(id: ids.make(), startedAt: Self.now, revision: revision), sets: [])
        try await source.save(try routine(named: "Pull", id: ids.make(), revision: Self.older))
        try await source.save(try profile(.kilograms, revision: Self.older))
        let schedule = pastSchedule(revision: revision)
        try await source.save(schedule)
        let target = InMemoryStores()

        try await restore(try await backup(of: source), into: target)

        #expect(await target.pastSchedules() == [schedule])
        #expect(await target.finishedWorkouts() == [finished])
        #expect(await target.unfinishedWorkout() == nil)
        #expect(await target.sets(inWorkout: finished.id) == [set])
        #expect(await target.routines() == source.routines())
        #expect(await target.profile() == source.profile())
    }

    @Test("An accepted increase and when it was accepted survive a restore")
    func acceptedIncrease() async throws {
        let source = InMemoryStores()
        var raised = try routine(named: "Push", id: ids.make(), revision: Self.older)
        raised.exercises = [
            RoutineExercise(
                id: ids.make(),
                exerciseID: ids.make(),
                targetSets: 3,
                repRange: 5...8,
                targetWeight: Weight(grams: 61_235),
                raisedAt: Self.now
            )
        ]
        try await source.save(raised)
        let target = InMemoryStores()

        try await restore(try await backup(of: source), into: target)

        #expect(await target.routines() == [raised])
    }

    @Test("Body weight entries round-trip, and a file without any restores as before")
    func bodyWeights() async throws {
        let source = InMemoryStores()
        let weight = BodyMetric(
            id: ids.make(),
            weight: try #require(Weight(grams: 81_250)),
            measuredAt: Self.now,
            revision: try #require(HybridTimestamp(encoded: Self.older))
        )
        try await source.save(weight)
        let target = InMemoryStores()

        try await restore(try await backup(of: source), into: target)
        #expect(await target.bodyWeights() == [weight])

        var records = try BackupRecords.decoder.decode(BackupRecords.self, from: try await backup(of: source))
        records.bodyWeights = nil
        let older = InMemoryStores()
        try await restore(try BackupRecords.encoder.encode(records), into: older)
        #expect(await older.bodyWeights().isEmpty)
    }

    @Test("A deleted exercise restores still deleted, so it stays out of the picker but keeps its name")
    func keepsDeletedExercises() async throws {
        let revision = try #require(HybridTimestamp(encoded: Self.older))
        let deleted = Exercise(
            id: ids.make(),
            name: "Sled Push",
            muscleGroup: .quadriceps,
            equipment: .machine,
            deletedAt: Self.now,
            revision: revision
        )
        let source = InMemoryStores()
        try await source.save(deleted)
        let target = InMemoryStores()

        try await restore(try await backup(of: source), into: target)

        #expect(await target.exercises() == [deleted])
    }

    @Test("A deleted routine restores still deleted, so its past workouts keep their name")
    func keepsDeletedRoutines() async throws {
        var deleted = try routine(named: "Push", id: ids.make(), revision: Self.older)
        deleted.deletedAt = Self.now
        let source = InMemoryStores()
        try await source.save(deleted)
        let target = InMemoryStores()

        try await restore(try await backup(of: source), into: target)

        #expect(await target.routines().isEmpty)
        #expect(await target.deletedRoutines() == [deleted])
    }

    @Test("A newer stored edit survives restoring an older backup")
    func keepsNewerEdits() async throws {
        let id = ids.make()
        let source = InMemoryStores()
        try await source.save(try routine(named: "Push", id: id, revision: Self.older))
        let target = InMemoryStores()
        try await target.save(try routine(named: "Push Day", id: id, revision: Self.newer))

        try await restore(try await backup(of: source), into: target)

        #expect(await target.routines().map(\.name) == ["Push Day"])
    }

    @Test("Newer backed-up settings apply to this install's profile instead of adding one")
    func adoptsProfile() async throws {
        let source = InMemoryStores()
        try await source.save(try profile(.kilograms, revision: Self.newer))
        let target = InMemoryStores()
        let current = try profile(.pounds, revision: Self.older)
        try await target.save(current)

        try await restore(try await backup(of: source), into: target)

        let restored = try #require(await target.profile())
        #expect(restored.id == current.id)
        #expect(restored.weightUnit == .kilograms)
    }

    @Test("Older backed-up settings apply on a new phone, but never replace a choice made there")
    func restoresSettingsOnNewPhone() async throws {
        let source = InMemoryStores()
        try await source.save(try profile(.kilograms, revision: Self.older))
        let data = try await backup(of: source)
        let skippedSetup = InMemoryStores()
        try await skippedSetup.save(try profile(.pounds, revision: Self.newer))
        let choseRest = InMemoryStores()
        var chosen = try profile(.pounds, revision: Self.newer)
        chosen.defaultRest = .seconds(45)
        try await choseRest.save(chosen)

        try await restore(data, into: skippedSetup)
        try await restore(data, into: choseRest)

        #expect(await skippedSetup.profile()?.weightUnit == .kilograms)
        #expect(await choseRest.profile() == chosen)
    }

    @Test("Edits after a restore sort later than the file, even if its phone's clock ran ahead")
    func movesClockPastBackup() async throws {
        let source = InMemoryStores()
        try await source.save(try routine(named: "Push", id: ids.make(), revision: Self.newer))
        let data = try await backup(of: source)
        let revisions = clock(at: Date(timeIntervalSince1970: 0))

        try await BackupImporter(stores: Self.stores(InMemoryStores()), revisions: revisions).importAll(from: data)

        #expect(await revisions.next() > (try #require(HybridTimestamp(encoded: Self.newer))))
    }

    @Test("A damaged file, a newer format or an invalid record saves nothing")
    func rejectsBadFiles() async throws {
        let source = InMemoryStores()
        try await source.save(try routine(named: "Legs", id: ids.make(), revision: Self.older))
        let text = try #require(String(data: try await backup(of: source), encoding: .utf8))
        let target = InMemoryStores()

        await #expect(throws: DataImportError.unreadable) { try await restore(Data("{}".utf8), into: target) }
        let newer = text.replacingOccurrences(of: "\"version\" : 1", with: "\"version\" : 2")
        await #expect(throws: DataImportError.newerVersion) { try await restore(Data(newer.utf8), into: target) }
        let blank = text.replacingOccurrences(of: "\"name\" : \"Legs\"", with: "\"name\" : \"\"")
        await #expect(throws: DataImportError.unreadable) { try await restore(Data(blank.utf8), into: target) }
        #expect(await target.routines().isEmpty)
    }
}

extension BackupImporterTests {
    @Test("My Week, rest days included, and a routine's category survive a restore")
    func plannedWeek() async throws {
        let revision = try #require(HybridTimestamp(encoded: Self.older))
        var pull = try routine(named: "Pull", id: ids.make(), revision: Self.older)
        pull.category = .pull
        let hotel = GymProfile(id: ids.make(), name: "Hotel", equipment: [.dumbbell, .bench], revision: revision)
        let monday = PlannedDay(weekday: .monday, routineID: pull.id, gymProfileID: hotel.id, revision: revision)
        let friday = PlannedDay(weekday: .friday, routineID: nil, revision: revision)
        let (source, target) = (InMemoryStores(), InMemoryStores())
        let day = try #require(CalendarDay(encoded: "2026-12-23"))
        let switched = SwitchedDay(day: day, gymProfileID: hotel.id, revision: revision)
        try await source.save(
            PlanChanges(routines: [pull], days: [monday, friday], switchedDays: [switched], places: [hotel])
        )

        try await restore(try await backup(of: source), into: target)

        #expect(await target.routines() == [pull])
        #expect(Set(await target.plannedDays()) == [monday, friday])
        #expect(await target.switchedDays() == [switched])
        #expect(await target.places() == [hotel])
    }
}
