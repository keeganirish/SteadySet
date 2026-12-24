/// Reps and sets matter equally.
private let repWeight = 0.5

extension TrainingProfile {
    /// How close `exercises` come to the sets and reps a preset plan uses for this goal and
    /// experience, from 0 to 1. Each exercise counts by its number of sets.
    func goalFit(of exercises: [RoutineExercise]) -> Double {
        let totalSets = exercises.reduce(0) { $0 + $1.targetSets }
        guard totalSets > 0 else { return 0 }
        let fit = exercises.reduce(0) { $0 + goalFit(of: $1) * Double($1.targetSets) }
        return fit / Double(totalSets)
    }

    /// A saved exercise doesn't say whether it's a main lift, so it's held to the closer role.
    private func goalFit(of exercise: RoutineExercise) -> Double {
        [SlotRole.main, .accessory]
            .map { role in
                let dose = goal.dose(for: role)
                let reps = exercise.repRange
                let repFit = Double(reps.filter(dose.reps.contains).count) / Double(reps.count)
                let sets = (planned: exercise.targetSets, wanted: dose.sets(for: experience))
                let setFit = Double(min(sets.planned, sets.wanted)) / Double(max(sets.planned, sets.wanted))
                return repFit * repWeight + setFit * (1 - repWeight)
            }
            .max() ?? 0
    }
}
