import Domain
import Foundation

extension WorkoutEntity {
    convenience init(_ workout: Workout) {
        self.init(id: workout.id, startedAt: workout.startedAt, revision: "")
        update(from: workout)
    }

    func update(from workout: Workout) {
        routineID = workout.routineID
        gymProfileID = workout.gymProfileID
        startedAt = workout.startedAt
        endedAt = workout.endedAt
        utcOffsetSeconds = workout.utcOffsetSeconds
        note = workout.note
        deletedAt = workout.deletedAt
        revision = workout.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> Workout {
        Workout(
            id: id,
            routineID: routineID,
            gymProfileID: gymProfileID,
            startedAt: startedAt,
            endedAt: endedAt,
            utcOffsetSeconds: utcOffsetSeconds,
            note: note,
            deletedAt: deletedAt,
            revision: try Column.revision(revision, record: id)
        )
    }
}

extension WorkoutSetEntity {
    convenience init(_ set: WorkoutSet) {
        self.init(id: set.id, workoutID: set.workoutID, exerciseID: set.exerciseID, kind: "", revision: "")
        update(from: set)
    }

    func update(from set: WorkoutSet) {
        workoutID = set.workoutID
        exerciseID = set.exerciseID
        position = set.position
        kind = set.kind.rawValue
        reps = set.reps
        grams = set.weight.grams
        rpe = set.rpe
        note = set.note
        completedAt = set.completedAt
        deletedAt = set.deletedAt
        revision = set.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> WorkoutSet {
        WorkoutSet(
            id: id,
            workoutID: workoutID,
            exerciseID: exerciseID,
            position: position,
            kind: try Column.decode(kind, as: SetKind.self, record: id),
            reps: reps,
            weight: try Column.weight(grams, record: id),
            rpe: rpe,
            note: note,
            completedAt: completedAt,
            deletedAt: deletedAt,
            revision: try Column.revision(revision, record: id)
        )
    }
}
