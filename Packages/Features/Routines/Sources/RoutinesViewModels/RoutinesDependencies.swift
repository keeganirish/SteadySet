import Domain
import Foundation

/// What the routine screens need from the app, injected so tests control storage, time and IDs.
public struct RoutinesDependencies: Sendable {
    let exercises: any ExerciseStore
    let routines: any RoutineStore
    let revisions: RevisionClock
    let now: @Sendable () -> Date
    let makeID: @Sendable () -> UUID
    let unit: @Sendable () -> WeightUnit

    /// Collects the dependencies. `unit` reads the person's current unit, used unless an exercise overrides it.
    public init(
        exercises: any ExerciseStore,
        routines: any RoutineStore,
        revisions: RevisionClock,
        now: @escaping @Sendable () -> Date,
        makeID: @escaping @Sendable () -> UUID,
        unit: @escaping @Sendable () -> WeightUnit
    ) {
        self.exercises = exercises
        self.routines = routines
        self.revisions = revisions
        self.now = now
        self.makeID = makeID
        self.unit = unit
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
