import Domain
import Foundation

/// What Settings needs from the app, injected so tests control storage and IDs.
public struct SettingsDependencies: Sendable {
    let stores: SettingsStores
    let revisions: RevisionClock
    let makeID: @Sendable () -> UUID
    /// Tells the app a changed profile was saved, so features pick up the new defaults.
    let didSave: @Sendable (UserProfile) -> Void
    let health: (any HealthRecorder)?

    /// Collects the dependencies. `health` is `nil` where the device has no health store.
    public init(
        stores: SettingsStores,
        revisions: RevisionClock,
        makeID: @escaping @Sendable () -> UUID,
        didSave: @escaping @Sendable (UserProfile) -> Void,
        health: (any HealthRecorder)?
    ) {
        self.stores = stores
        self.revisions = revisions
        self.makeID = makeID
        self.didSave = didSave
        self.health = health
    }
}

/// Where Settings reads and writes the person's data.
public struct SettingsStores: Sendable {
    let profiles: any ProfileStore
    let eraser: any DataEraser
    let exporter: any DataExporter
    let importer: any DataImporter

    /// Collects the stores.
    public init(
        profiles: any ProfileStore,
        eraser: any DataEraser,
        exporter: any DataExporter,
        importer: any DataImporter
    ) {
        self.profiles = profiles
        self.eraser = eraser
        self.exporter = exporter
        self.importer = importer
    }
}

/// A file made for the person to save outside the app.
public struct ExportedFile: Equatable, Sendable {
    /// What the file holds.
    public enum Kind: Equatable, Sendable {
        /// Everything stored, to restore later.
        case backup
        /// Finished workouts' sets as comma-separated values, for a spreadsheet.
        case workoutTable
    }

    /// What the file holds.
    public let kind: Kind
    /// The file's contents.
    public let data: Data

    /// A file of `kind` holding `data`.
    public init(kind: Kind, data: Data) {
        self.kind = kind
        self.data = data
    }
}

/// What went wrong, for the screen to explain.
public enum SettingsFailure: Error, Equatable, Sendable {
    /// The profile couldn't be read or saved; the screen shows what's stored.
    case saveFailed
    /// Erasing failed; nothing was deleted.
    case eraseFailed
    /// The backup file couldn't be made or saved.
    case exportFailed
    /// The chosen file couldn't be restored, for the reason given.
    case restoreFailed(DataImportError)
    /// Saving to Apple Health was turned on but not allowed; it stays off.
    case healthNotAllowed
}
