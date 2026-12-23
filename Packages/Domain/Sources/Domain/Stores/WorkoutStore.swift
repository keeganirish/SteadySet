import Foundation

/// Reads and writes workouts and their sets.
///
/// Implementations never return soft-deleted records, validate before saving, and never let an
/// older revision overwrite a newer one, so callers can't forget any of the three.
public protocol WorkoutStore: Sendable {
    /// The workout that was started but never finished, to restore after a crash or relaunch.
    func unfinishedWorkout() async throws -> Workout?

    /// Finished workouts, newest first.
    func finishedWorkouts() async throws -> [Workout]

    /// Sets of one workout in logging order.
    func sets(inWorkout workoutID: UUID) async throws -> [WorkoutSet]

    /// Sets of every live workout in logging order, keyed by workout, so reading a whole history
    /// takes one query. A workout without sets has no entry.
    func setsByWorkout() async throws -> [UUID: [WorkoutSet]]

    /// Every set of one exercise outside deleted workouts, for records, overload suggestions
    /// and last-session values.
    func sets(ofExercise exerciseID: UUID) async throws -> [WorkoutSet]

    /// Saves a workout and its sets in one transaction, so a crash leaves all or none (D-03).
    func save(_ workout: Workout, sets: [WorkoutSet]) async throws
}
