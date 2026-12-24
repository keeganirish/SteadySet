import Foundation

extension Routine {
    /// This routine with its targets changed to what was done in a workout, for
    /// "Save and update routine".
    ///
    /// Each exercise takes its set count and heaviest working weight; its rep range is the
    /// person's plan and stays as set. Exercises skipped this time keep their targets, so one short session
    /// doesn't erase the plan, and an increase accepted after the last set stays too. An exercise planned
    /// in two places keeps both set counts, since the sets done can't be told apart; exercises added
    /// mid-workout are appended in the order done.
    public func updated(toMatch sets: [WorkoutSet], revision: HybridTimestamp, makeID: () -> UUID) -> Routine {
        let performed = SetList(sets).exercises.compactMap { group -> (UUID, [WorkoutSet])? in
            let working = group.sets.filter { $0.kind == .working && $0.completedAt != nil }
            return working.isEmpty ? nil : (group.exerciseID, working)
        }
        var updated = self
        for (exerciseID, working) in performed {
            let matching = updated.exercises.indices.filter { updated.exercises[$0].exerciseID == exerciseID }
            if matching.isEmpty {
                let reps = Limits.targetReps.clamped(working.map(\.reps).max() ?? 1)
                var entry = RoutineExercise(id: makeID(), exerciseID: exerciseID, targetSets: 1, repRange: reps...reps)
                entry.apply(working, updatesSetCount: true)
                updated.exercises.append(entry)
            }
            for index in matching {
                updated.exercises[index].apply(working, updatesSetCount: matching.count == 1)
            }
        }
        updated.revision = revision
        return updated
    }
}

extension RoutineExercise {
    mutating func apply(_ working: [WorkoutSet], updatesSetCount: Bool) {
        // Weights are compared as they'd be repeated, so an increase accepted after the last set survives.
        guard let heaviest = working.map(nextWeight).max() else { return }
        if updatesSetCount { targetSets = Limits.targetSets.clamped(working.count) }
        targetWeight = heaviest
    }
}

extension ClosedRange<Int> {
    func clamped(_ value: Int) -> Int {
        Swift.min(Swift.max(value, lowerBound), upperBound)
    }
}
