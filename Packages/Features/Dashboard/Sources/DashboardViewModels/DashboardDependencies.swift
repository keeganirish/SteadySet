import Domain
import Foundation

/// What the summary screen needs from the app, injected so tests control storage and time.
public struct DashboardDependencies: Sendable {
    /// Remembers the missed day the person said "No thanks" to, so the offer stays dismissed
    /// across launches. A side effect on device storage, so it sits behind this seam.
    public struct DismissedMissedDay: Sendable {
        let read: @Sendable () -> Date?
        let write: @Sendable (Date) -> Void

        /// Wraps where the dismissed day is kept.
        public init(read: @escaping @Sendable () -> Date?, write: @escaping @Sendable (Date) -> Void) {
            self.read = read
            self.write = write
        }
    }

    /// The stores the summary reads.
    public struct Stores: Sendable {
        let workouts: any WorkoutStore
        let routines: any RoutineStore
        let exercises: any ExerciseStore

        /// Collects the stores.
        public init(workouts: any WorkoutStore, routines: any RoutineStore, exercises: any ExerciseStore) {
            self.workouts = workouts
            self.routines = routines
            self.exercises = exercises
        }
    }

    let workouts: any WorkoutStore
    let routines: any RoutineStore
    let exercises: any ExerciseStore
    let dismissedMissedDay: DismissedMissedDay
    let calendar: Calendar
    let now: @Sendable () -> Date

    /// Collects the dependencies.
    public init(
        stores: Stores,
        dismissedMissedDay: DismissedMissedDay,
        calendar: Calendar,
        now: @escaping @Sendable () -> Date
    ) {
        workouts = stores.workouts
        routines = stores.routines
        exercises = stores.exercises
        self.dismissedMissedDay = dismissedMissedDay
        self.calendar = calendar
        self.now = now
    }
}

/// What went wrong, for the screen to explain.
public enum DashboardFailure: Error, Equatable, Sendable {
    /// Workouts, routines or exercises couldn't be read.
    case loadFailed
    /// A body weight couldn't be saved.
    case saveFailed
    /// A typed body weight isn't possible.
    case invalidValue
}
