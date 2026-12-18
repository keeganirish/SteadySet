import Domain
import Foundation

/// What the dashboard needs from the app, injected so tests control storage, time and IDs.
public struct DashboardDependencies: Sendable {
    /// The stores the dashboard reads, and the profile it writes.
    public struct Stores: Sendable {
        let workouts: any WorkoutStore
        let routines: any RoutineStore
        let profiles: any ProfileStore

        /// Collects the stores.
        public init(workouts: any WorkoutStore, routines: any RoutineStore, profiles: any ProfileStore) {
            self.workouts = workouts
            self.routines = routines
            self.profiles = profiles
        }
    }

    let workouts: any WorkoutStore
    let routines: any RoutineStore
    let profiles: any ProfileStore
    let revisions: RevisionClock
    let calendar: Calendar
    let now: @Sendable () -> Date
    let makeID: @Sendable () -> UUID
    let unit: WeightUnit

    /// Collects the dependencies; `unit` seeds the profile the first time one is saved.
    public init(
        stores: Stores,
        revisions: RevisionClock,
        calendar: Calendar,
        now: @escaping @Sendable () -> Date,
        makeID: @escaping @Sendable () -> UUID,
        unit: WeightUnit
    ) {
        workouts = stores.workouts
        routines = stores.routines
        profiles = stores.profiles
        self.revisions = revisions
        self.calendar = calendar
        self.now = now
        self.makeID = makeID
        self.unit = unit
    }
}

/// What went wrong, for the screen to explain. Nothing is half-saved in either case.
public enum DashboardFailure: Error, Equatable, Sendable {
    /// Workouts, routines or the profile couldn't be read.
    case loadFailed
    /// The new weekly target couldn't be saved and was not applied.
    case saveFailed
}
