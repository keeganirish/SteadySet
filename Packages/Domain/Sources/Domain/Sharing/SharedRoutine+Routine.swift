import Foundation

extension SharedRoutine {
    /// What a friend gets of `routine`, done on `weekdays`. The weight targets and place are left out.
    public init(_ routine: Routine, on weekdays: Set<Weekday> = [], in catalog: ExerciseCatalog) {
        self.init(
            name: routine.name,
            weekdays: weekdays,
            exercises: routine.exercises.compactMap { entry in
                // An exercise missing from the catalog has no name to send, and none on this phone either.
                catalog[entry.exerciseID].map { SharedExercise(entry, of: $0) }
            }
        )
    }
}

extension SharedExercise {
    // The exercise's own rest is sent in full: the receiver may have changed theirs.
    init(_ entry: RoutineExercise, of exercise: Exercise) {
        self.init(
            movement: SharedMovement(exercise),
            targetSets: entry.targetSets,
            repRange: entry.repRange,
            rest: entry.rest ?? exercise.defaultRest
        )
    }
}

extension SharedMovement {
    init(_ exercise: Exercise) {
        guard !ExerciseLibrary.contains(exercise.id) else {
            self = .builtIn(exercise.id)
            return
        }
        self = .custom(
            CustomMovement(name: exercise.name, muscleGroup: exercise.muscleGroup, equipment: exercise.equipment)
        )
    }
}
