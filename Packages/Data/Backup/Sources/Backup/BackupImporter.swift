import Domain
import Foundation

/// Restores a file from ``BackupExporter``, merging it with what is already stored.
public struct BackupImporter: DataImporter {
    private let stores: BackupStores
    private let revisions: RevisionClock

    /// An importer saving into `stores`. `revisions` is the clock later edits use.
    public init(stores: BackupStores, revisions: RevisionClock) {
        self.stores = stores
        self.revisions = revisions
    }

    /// Reads and checks the whole file before saving anything. Stores skip a record whose
    /// stored copy has a newer revision, so restoring an old backup never undoes later edits.
    /// A workout still in progress in the file is left out: it would sit beside the current one.
    public func importAll(from data: Data) async throws(DataImportError) {
        let records = try Self.read(data)
        let profile = try records.profile?.domainValue()
        let exercises = try records.exercises.map { record throws(DataImportError) in try record.domainValue() }
        let routines = try records.routines.map { record throws(DataImportError) in try record.domainValue() }
        let plannedDays = try records.plannedDays.map { record throws(DataImportError) in try record.domainValue() }
        let workouts = try records.workouts.filter { $0.endedAt != nil }
            .map { record throws(DataImportError) in try record.domainValue() }
        let bodyWeights = try (records.bodyWeights ?? []).map { record throws(DataImportError) in
            try record.domainValue()
        }
        let pastSchedules = try (records.pastSchedules ?? []).map { record throws(DataImportError) in
            try record.domainValue()
        }
        // A file from a phone whose clock ran ahead would otherwise make later edits look
        // older than what they change, and the stores would skip them.
        var restored = [profile?.revision].compactMap(\.self)
        restored += exercises.map(\.revision) + routines.map(\.revision) + bodyWeights.map(\.revision)
        restored += plannedDays.map(\.revision)
        restored += workouts.flatMap { [$0.workout.revision] + $0.sets.map(\.revision) }
        if let latest = restored.max() { await revisions.observe(latest) }
        do {
            if let profile { try await restore(profile) }
            for exercise in exercises { try await stores.exercises.save(exercise) }
            try await stores.routines.save(routines, days: plannedDays)
            for schedule in pastSchedules { try await stores.routines.save(schedule) }
            for (workout, sets) in workouts { try await stores.workouts.save(workout, sets: sets) }
            for metric in bodyWeights { try await stores.bodyWeights.save(metric) }
        } catch {
            throw .saveFailed
        }
    }

    // There is one profile per install, so the file's settings are applied to the one stored
    // here rather than saved as a second profile. They apply if they are newer, or if nothing
    // has been chosen here: a new phone's profile is always newer than the backup.
    private func restore(_ profile: UserProfile) async throws {
        guard let current = try await stores.profiles.profile(), current.id != profile.id else {
            try await stores.profiles.save(profile)
            return
        }
        guard current.revision < profile.revision || Self.isUntouched(current) else { return }
        try await stores.profiles.save(
            UserProfile(
                id: current.id,
                weightUnit: profile.weightUnit,
                activeGymProfileID: profile.activeGymProfileID,
                defaultRest: profile.defaultRest,
                training: profile.training,
                hasFinishedOnboarding: profile.hasFinishedOnboarding,
                revision: await revisions.next()
            )
        )
    }

    /// Whether setup was skipped and nothing changed in Settings since.
    private static func isUntouched(_ profile: UserProfile) -> Bool {
        profile.training == nil && profile.preferences == .standard
    }

    private static func read(_ data: Data) throws(DataImportError) -> BackupRecords {
        // The version is read on its own first, so a newer file is reported as newer rather
        // than as unreadable when its shape has changed.
        guard let header = try? JSONDecoder().decode(Header.self, from: data) else { throw .unreadable }
        guard header.version <= BackupRecords.currentVersion else { throw .newerVersion }
        guard header.version > 0 else { throw .unreadable }
        do {
            return try BackupRecords.decoder.decode(BackupRecords.self, from: data)
        } catch {
            throw .unreadable
        }
    }

    private struct Header: Decodable {
        var version: Int
    }
}
