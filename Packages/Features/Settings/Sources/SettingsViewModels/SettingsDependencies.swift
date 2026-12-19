import Domain
import Foundation

/// What Settings needs from the app, injected so tests control storage and IDs.
public struct SettingsDependencies: Sendable {
    let profiles: any ProfileStore
    let eraser: any DataEraser
    let revisions: RevisionClock
    let makeID: @Sendable () -> UUID
    /// Tells the app a changed profile was saved, so features pick up the new defaults.
    let didSave: @Sendable (UserProfile) -> Void

    /// Collects the dependencies.
    public init(
        stores: (profiles: any ProfileStore, eraser: any DataEraser),
        revisions: RevisionClock,
        makeID: @escaping @Sendable () -> UUID,
        didSave: @escaping @Sendable (UserProfile) -> Void
    ) {
        (profiles, eraser) = stores
        self.revisions = revisions
        self.makeID = makeID
        self.didSave = didSave
    }
}

/// What went wrong, for the screen to explain.
public enum SettingsFailure: Error, Equatable, Sendable {
    /// The profile couldn't be read or saved; the screen shows what's stored.
    case saveFailed
    /// Erasing failed; nothing was deleted.
    case eraseFailed
}
