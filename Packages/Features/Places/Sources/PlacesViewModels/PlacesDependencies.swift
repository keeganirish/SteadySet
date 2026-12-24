import Domain
import Foundation

/// What the place screens need from the app, injected so tests control storage, time and IDs.
public struct PlacesDependencies: Sendable {
    /// Where places, the plan and the workouts that lock a day are kept.
    public struct Stores: Sendable {
        let routines: any RoutineStore
        let exercises: any ExerciseStore
        let workouts: any WorkoutStore
        let profiles: any ProfileStore

        /// Collects the stores.
        public init(
            routines: any RoutineStore,
            exercises: any ExerciseStore,
            workouts: any WorkoutStore,
            profiles: any ProfileStore
        ) {
            self.routines = routines
            self.exercises = exercises
            self.workouts = workouts
            self.profiles = profiles
        }
    }

    let stores: Stores
    let revisions: RevisionClock
    let time: (now: @Sendable () -> Date, calendar: Calendar)
    let makeID: @Sendable () -> UUID
    /// What the default place is called, in the person's language, until they rename it.
    let defaultName: @Sendable (TrainingProfile?) -> String

    /// Collects the dependencies.
    public init(
        stores: Stores,
        revisions: RevisionClock,
        time: (now: @Sendable () -> Date, calendar: Calendar),
        makeID: @escaping @Sendable () -> UUID,
        defaultName: @escaping @Sendable (TrainingProfile?) -> String
    ) {
        self.stores = stores
        self.revisions = revisions
        self.time = time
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
