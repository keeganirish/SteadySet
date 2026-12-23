import Domain
import Foundation

/// What the place screens need from the app, injected so tests control storage, time and IDs.
public struct PlacesDependencies: Sendable {
    let routines: any RoutineStore
    let profiles: any ProfileStore
    let revisions: RevisionClock
    let now: @Sendable () -> Date
    let makeID: @Sendable () -> UUID
    /// What the default place is called, in the person's language, until they rename it.
    let defaultName: @Sendable (TrainingProfile?) -> String

    /// Collects the dependencies.
    public init(
        stores: (routines: any RoutineStore, profiles: any ProfileStore),
        revisions: RevisionClock,
        now: @escaping @Sendable () -> Date,
        makeID: @escaping @Sendable () -> UUID,
        defaultName: @escaping @Sendable (TrainingProfile?) -> String
    ) {
        (routines, profiles) = stores
        self.revisions = revisions
        self.now = now
        self.makeID = makeID
        self.defaultName = defaultName
    }
}

/// What went wrong, for the screen to explain. Nothing is half-saved in either case.
public enum PlacesFailure: Error, Equatable, Sendable {
    /// Stored places couldn't be read.
    case loadFailed
    /// A change couldn't be saved and was not applied.
    case saveFailed
}
