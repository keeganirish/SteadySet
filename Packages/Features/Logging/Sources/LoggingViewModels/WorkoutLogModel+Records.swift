import Domain
import Foundation

extension WorkoutLogModel {
    /// Whether `set` beat the person's best for its exercise when it was checked off, counting
    /// other workouts and the sets checked off before it today. Nothing counts as a record during
    /// the first workout of an exercise, or when correcting a past workout.
    public func isRecord(_ set: WorkoutSet) -> Bool {
        guard isActive, let checkedAt = set.completedAt, let workoutID = workout?.id else { return false }
        let otherWorkouts = earlierSets[set.exerciseID, default: []].filter { $0.workoutID != workoutID }
        guard !otherWorkouts.isEmpty else { return false }
        let earlierToday = setList.sets.filter { other in
            other.exerciseID == set.exerciseID && other.completedAt.map { $0 < checkedAt } ?? false
        }
        return !PersonalRecord.achieved(by: set, comparedWith: otherWorkouts + earlierToday).isEmpty
    }
}
