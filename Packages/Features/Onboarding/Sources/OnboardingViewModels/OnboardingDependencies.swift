import Domain
import Foundation

/// What first-launch setup needs from the app, injected so tests control storage and IDs.
public struct OnboardingDependencies: Sendable {
    let profiles: any ProfileStore
    let exercises: any ExerciseStore
    let routines: any RoutineStore
    let revisions: RevisionClock
    let makeID: @Sendable () -> UUID
    /// The routine name for a day of a split, localized by the view layer.
    let dayName: @Sendable (ProgramDay) -> String

    /// Collects the dependencies.
    public init(
        profiles: any ProfileStore,
        exercises: any ExerciseStore,
        routines: any RoutineStore,
        revisions: RevisionClock,
        makeID: @escaping @Sendable () -> UUID,
        dayName: @escaping @Sendable (ProgramDay) -> String
    ) {
        self.profiles = profiles
        self.exercises = exercises
        self.routines = routines
        self.revisions = revisions
        self.makeID = makeID
        self.dayName = dayName
    }
}

/// What went wrong, for the screen to explain.
public enum OnboardingFailure: Error, Equatable, Sendable {
    /// The answers or the plan couldn't be saved; setup stays open so the person can retry.
    case saveFailed
    /// Saved routines couldn't be read, so they can't fill the week.
    case loadFailed
}
