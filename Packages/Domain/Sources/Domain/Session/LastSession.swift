import Foundation

/// What the person lifted the last time they did an exercise, shown beside each set and used
/// to prefill it.
public enum LastSession {
    /// Checked-off sets of `exerciseID` from the newest finished workout that has any.
    ///
    /// - Parameters:
    ///   - history: Every live set of the exercise, as ``WorkoutStore/sets(ofExercise:)`` returns them.
    ///   - finished: Finished workouts, newest first. A workout missing from it, such as the one
    ///     in progress or a deleted one, never counts as the last session.
    public static func sets(of exerciseID: UUID, in history: [WorkoutSet], finished: [Workout]) -> [WorkoutSet] {
        let completed = Dictionary(grouping: history.filter { $0.exerciseID == exerciseID && $0.completedAt != nil }) {
            $0.workoutID
        }
        for workout in finished {
            if let sets = completed[workout.id] {
                return sets.sorted { $0.position < $1.position }
            }
        }
        return []
    }
}

extension Routine {
    /// The sets a workout started from this routine opens with.
    ///
    /// Each set is prefilled from the matching set last session, or its last set if this one
    /// is new, so repeating last week takes one tap per set. A set done before the person
    /// accepted an increase takes the raised weight. Exercises never logged before start from
    /// the routine's targets.
    public func plannedSets(
        workoutID: UUID,
        lastSessions: [UUID: [WorkoutSet]],
        revision: HybridTimestamp,
        makeID: () -> UUID
    ) -> [WorkoutSet] {
        var planned: [WorkoutSet] = []
        for entry in exercises {
            let previous = lastSessions[entry.exerciseID, default: []].filter { $0.kind == .working }
            for index in 0..<entry.targetSets {
                let source = index < previous.count ? previous[index] : previous.last
                planned.append(
                    WorkoutSet(
                        id: makeID(),
                        workoutID: workoutID,
                        exerciseID: entry.exerciseID,
                        position: planned.count,
                        reps: source?.reps ?? entry.repRange.lowerBound,
                        weight: source.map(entry.nextWeight) ?? entry.targetWeight ?? .zero,
                        revision: revision
                    )
                )
            }
        }
        return planned
    }
}

extension RoutineExercise {
    /// The weight to repeat `set` at: its own, or the target when that was raised after the set was done.
    func nextWeight(after set: WorkoutSet) -> Weight {
        guard let targetWeight, let raisedAt, let completedAt = set.completedAt, completedAt <= raisedAt else {
            return set.weight
        }
        return max(set.weight, targetWeight)
    }
}
