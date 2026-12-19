import Domain
import Foundation

/// Restores a file from ``BackupExporter``, merging it with what is already stored.
public struct BackupImporter: DataImporter {
    private let stores: BackupStores

    /// An importer saving into `stores`.
    public init(stores: BackupStores) {
        self.stores = stores
    }

    /// Reads and checks the whole file before saving anything. Stores skip a record whose
    /// stored copy has a newer revision, so restoring an old backup never undoes later edits.
    /// A workout still in progress in the file is left out: it would sit beside the current one.
    public func importAll(from data: Data) async throws(DataImportError) {
        let records = try Self.read(data)
        let profile = try records.profile?.domainValue()
        let exercises = try records.exercises.map { record throws(DataImportError) in try record.domainValue() }
        let routines = try records.routines.map { record throws(DataImportError) in try record.domainValue() }
        let workouts = try records.workouts.filter { $0.endedAt != nil }
            .map { record throws(DataImportError) in try record.domainValue() }
        let bodyWeights = try (records.bodyWeights ?? []).map { record throws(DataImportError) in
            try record.domainValue()
        }
        do {
            if let profile { try await restore(profile) }
            for exercise in exercises { try await stores.exercises.save(exercise) }
            for routine in routines { try await stores.routines.save(routine) }
            for (workout, sets) in workouts { try await stores.workouts.save(workout, sets: sets) }
            for metric in bodyWeights { try await stores.bodyWeights.save(metric) }
        } catch {
            throw .saveFailed
        }
    }

    // There is one profile per install, so the file's settings are applied to the one stored
    // here, if they are newer, rather than saved as a second profile.
    private func restore(_ profile: UserProfile) async throws {
        guard let current = try await stores.profiles.profile(), current.id != profile.id else {
            try await stores.profiles.save(profile)
            return
        }
        guard current.revision < profile.revision else { return }
        try await stores.profiles.save(
            UserProfile(
                id: current.id,
                weightUnit: profile.weightUnit,
                activeGymProfileID: profile.activeGymProfileID,
                defaultRest: profile.defaultRest,
                training: profile.training,
                hasFinishedOnboarding: profile.hasFinishedOnboarding,
                revision: profile.revision
            )
        )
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
