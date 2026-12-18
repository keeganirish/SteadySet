import Foundation

extension Routine {
    /// This routine with its targets changed to what was done in a workout, for
    /// "Save and update routine".
    ///
    /// Each exercise takes its set count, heaviest working weight and the most reps done at
    /// that weight. Exercises skipped this time keep their targets, so one short session
    /// doesn't erase the plan; exercises added mid-workout are appended in the order done.
    public func updated(toMatch sets: [WorkoutSet], revision: HybridTimestamp, makeID: () -> UUID) -> Routine {
        let performed = SetList(sets).exercises.compactMap { group -> (UUID, [WorkoutSet])? in
            let working = group.sets.filter { $0.kind == .working && $0.completedAt != nil }
            return working.isEmpty ? nil : (group.exerciseID, working)
        }
        var updated = self
        for (exerciseID, working) in performed {
            let matching = updated.exercises.indices.filter { updated.exercises[$0].exerciseID == exerciseID }
            if matching.isEmpty {
                var entry = RoutineExercise(id: makeID(), exerciseID: exerciseID, targetSets: 1, targetReps: 1)
                entry.apply(working)
                updated.exercises.append(entry)
            }
            for index in matching {
                updated.exercises[index].apply(working)
            }
        }
        updated.revision = revision
        return updated
    }
}

extension RoutineExercise {
    mutating func apply(_ working: [WorkoutSet]) {
        guard let heaviest = working.map(\.weight).max() else { return }
        let reps = working.filter { $0.weight == heaviest }.map(\.reps).max() ?? targetReps
        targetSets = Limits.targetSets.clamped(working.count)
        targetReps = Limits.targetReps.clamped(reps)
        targetWeight = heaviest
    }
}

extension ClosedRange<Int> {
    func clamped(_ value: Int) -> Int {
        Swift.min(Swift.max(value, lowerBound), upperBound)
    }
}
