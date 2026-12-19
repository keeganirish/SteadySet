import Domain
import DomainTestDoubles
import Foundation
import Testing

@testable import SettingsViewModels

@MainActor
struct SettingsModelTests {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    nonisolated private static let now = Date(timeIntervalSince1970: 1_797_422_400)

    private let stores = InMemoryStores()
    private let saved = SavedProfiles()
    private let backups = FixedBackups()
    private let health = RecordingHealth()
    private let model: SettingsModel

    init() {
        model = Self.model(stores: stores, saved: saved, backups: backups, health: health)
    }

    private static func model(
        stores: InMemoryStores,
        saved: SavedProfiles,
        backups: FixedBackups,
        health: (any HealthRecorder)?
    ) -> SettingsModel {
        let ids = SequentialIDs()
        let saved = saved
        let revisions = RevisionClock(resuming: nil, node: ids.make(), now: { Self.now }, persist: { _ in })
        return SettingsModel(
            dependencies: SettingsDependencies(
                stores: SettingsStores(profiles: stores, eraser: stores, exporter: backups, importer: backups),
                revisions: revisions,
                makeID: { ids.make() },
                didSave: { saved.append($0) },
                health: health
            )
        )
    }

    @Test("Saving to Health turns on when allowed, and erasing turns it off")
    func togglesHealth() async {
        await model.load()
        #expect(!model.savesToHealth && model.isHealthAvailable)

        await model.setSavesToHealth(true)
        #expect(model.savesToHealth)
        #expect(await health.isEnabled())

        await model.eraseAll()
        #expect(!model.savesToHealth)
        #expect(!(await health.isEnabled()))
    }

    @Test("Saving to Health stays off and explains why when not allowed; it's hidden without Health")
    func healthNotAllowed() async {
        let declined = Self.model(
            stores: stores,
            saved: saved,
            backups: backups,
            health: RecordingHealth(allowsAccess: false)
        )
        await declined.setSavesToHealth(true)
        #expect(!declined.savesToHealth)
        #expect(declined.failure == .healthNotAllowed)

        let unavailable = Self.model(stores: stores, saved: saved, backups: backups, health: nil)
        #expect(!unavailable.isHealthAvailable)
    }

    @Test("Without a stored profile the standard defaults show")
    func showsStandardDefaults() async {
        await model.load()

        #expect(model.unit == Preferences.standard.unit)
        #expect(model.rest == Preferences.standard.rest)
        #expect(model.training == nil)
    }

    @Test("The setup answers show once loaded")
    func showsTraining() async throws {
        let training = TrainingProfile(
            goal: .strength,
            experience: .new,
            weekdays: [.monday, .thursday],
            tier: .dumbbells,
            hasPullUpBar: false
        )
        let ids = SequentialIDs()
        var clock = HybridLogicalClock(node: ids.make())
        let revision = clock.tick(now: Self.now)
        try await stores.save(UserProfile(id: ids.make(), weightUnit: .pounds, training: training, revision: revision))

        await model.load()

        #expect(model.training == training)
    }

    @Test("Changing the unit and rest saves the profile and tells the app")
    func savesChanges() async throws {
        await model.load()

        await model.setUnit(.kilograms)
        await model.setRest(.seconds(120))

        let profile = try #require(await stores.profile())
        #expect(profile.preferences == Preferences(unit: .kilograms, rest: .seconds(120)))
        #expect(profile.hasFinishedOnboarding)
        #expect(saved.profiles.last == profile)
        #expect(model.rest == .seconds(120))
    }

    @Test("Rest is kept within the allowed range")
    func clampsRest() async {
        await model.setRest(.seconds(-15))
        #expect(model.rest == SettingsModel.restRange.lowerBound)

        await model.setRest(.seconds(7_200))
        #expect(model.rest == SettingsModel.restRange.upperBound)
    }

    @Test("A failed save keeps the stored values and reports the failure")
    func saveFailure() async {
        await stores.setFailsWrites(true)

        await model.setUnit(.kilograms)

        #expect(model.unit == .pounds)
        #expect(model.failure == .saveFailed)
        #expect(saved.profiles.isEmpty)
    }

    @Test("Erasing deletes the profile and everything else, then resets the screen")
    func erases() async throws {
        await model.setUnit(.kilograms)

        await model.eraseAll()

        #expect(await stores.profile() == nil)
        #expect(model.isErased)
        #expect(model.unit == .pounds)
    }

    @Test("A failed erase keeps everything and reports the failure")
    func eraseFailure() async {
        await model.setUnit(.kilograms)
        await stores.setFailsWrites(true)

        await model.eraseAll()

        #expect(await stores.profile() != nil)
        #expect(!model.isErased)
        #expect(model.failure == .eraseFailed)
    }

    @Test("An export offers the backup file until the person has saved it")
    func export() async {
        await model.export(.backup)
        #expect(model.exported == ExportedFile(kind: .backup, data: FixedBackups.contents))

        model.finishExport(failed: false)

        #expect(model.exported == nil)
        #expect(model.failure == nil)
    }

    @Test("A workout table export offers that file")
    func exportTable() async {
        await model.export(.workoutTable)

        #expect(model.exported == ExportedFile(kind: .workoutTable, data: FixedBackups.table))
    }

    @Test("A backup that can't be made or saved is reported")
    func exportFailure() async {
        await backups.setFails(true)
        await model.export(.backup)
        #expect(model.exported == nil)
        #expect(model.failure == .exportFailed)

        model.failure = nil
        await backups.setFails(false)
        await model.export(.backup)
        model.finishExport(failed: true)

        #expect(model.exported == nil)
        #expect(model.failure == .exportFailed)
    }

    @Test("A restored backup is reported and its settings take effect")
    func restore() async throws {
        let revision = await RevisionClock(
            resuming: nil,
            node: SequentialIDs().make(),
            now: { Self.now },
            persist: { _ in }
        ).next()
        await backups.setRestores(
            UserProfile(id: SequentialIDs().make(), weightUnit: .kilograms, revision: revision),
            into: stores
        )

        await model.restoreBackup(FixedBackups.contents)

        #expect(model.isRestored)
        #expect(model.unit == .kilograms)
        #expect(saved.profiles.map(\.weightUnit) == [.kilograms])
    }

    @Test("A file that can't be read or restored is reported")
    func restoreFailure() async {
        await model.restoreBackup(nil)
        #expect(model.failure == .restoreFailed(.unreadable))

        await model.restoreBackup(Data("other".utf8))
        #expect(model.failure == .restoreFailed(.unreadable))

        await backups.setFails(true)
        await model.restoreBackup(FixedBackups.contents)
        #expect(model.failure == .restoreFailed(.saveFailed))
        #expect(!model.isRestored)
    }
}

/// Profiles passed to `didSave`, in order.
final class SavedProfiles: @unchecked Sendable {  // SAFETY: only touched from the main actor in tests.
    private(set) var profiles: [UserProfile] = []

    func append(_ profile: UserProfile) {
        profiles.append(profile)
    }
}

/// Exports fixed contents and imports by saving a fixed profile, or fails on demand.
actor FixedBackups: DataExporter, DataImporter {
    struct Failure: Error {}

    static let contents = Data("backup".utf8)
    static let table = Data("table".utf8)
    private var fails = false
    private var restoring: (profile: UserProfile, store: any ProfileStore)?

    func setFails(_ fails: Bool) {
        self.fails = fails
    }

    func setRestores(_ profile: UserProfile, into store: any ProfileStore) {
        restoring = (profile, store)
    }

    func exportAll() throws -> Data {
        guard !fails else { throw Failure() }
        return Self.contents
    }

    func exportWorkoutTable() throws -> Data {
        guard !fails else { throw Failure() }
        return Self.table
    }

    func importAll(from data: Data) async throws(DataImportError) {
        guard data == Self.contents else { throw .unreadable }
        guard !fails else { throw .saveFailed }
        if let restoring {
            do {
                try await restoring.store.save(restoring.profile)
            } catch {
                throw .saveFailed
            }
        }
    }
}
