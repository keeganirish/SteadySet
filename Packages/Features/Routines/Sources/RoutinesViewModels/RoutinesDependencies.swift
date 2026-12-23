import Domain
import Foundation

/// What the routine screens need from the app, injected so tests control storage, time and IDs.
public struct RoutinesDependencies: Sendable {
    let exercises: any ExerciseStore
    let routines: any RoutineStore
    let workouts: any WorkoutStore
    let revisions: RevisionClock
    let now: @Sendable () -> Date
    let makeID: @Sendable () -> UUID
    let preferences: @Sendable () -> Preferences
    let shareLink: SharedWorkoutLink

    /// Collects the dependencies. `preferences` gives the person's unit and rest where nothing else sets them;
    /// `shareLink` makes the links that carry routines to a friend.
    public init(
        exercises: any ExerciseStore,
        routines: any RoutineStore,
        workouts: any WorkoutStore,
        revisions: RevisionClock,
        now: @escaping @Sendable () -> Date,
        makeID: @escaping @Sendable () -> UUID,
        preferences: @escaping @Sendable () -> Preferences,
        shareLink: SharedWorkoutLink
    ) {
        self.exercises = exercises
        self.routines = routines
        self.workouts = workouts
        self.revisions = revisions
        self.now = now
        self.makeID = makeID
        self.preferences = preferences
        self.shareLink = shareLink
    }
}

/// What went wrong, for the screen to explain. Nothing is half-saved in either case.
public enum RoutinesFailure: Error, Equatable, Sendable {
    /// Stored routines or exercises couldn't be read.
    case loadFailed
    /// A change couldn't be saved and was not applied.
    case saveFailed
    /// A typed value is out of range and was not applied.
    case invalidValue
}
