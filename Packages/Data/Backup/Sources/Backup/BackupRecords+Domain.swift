import Domain
import Foundation

extension ProfileRecord {
    init(_ profile: UserProfile) {
        id = profile.id
        weightUnit = profile.weightUnit.rawValue
        activeGymProfileID = profile.activeGymProfileID
        defaultRestSeconds = profile.defaultRest?.wholeSeconds
        training = profile.training.map(TrainingRecord.init)
        hasFinishedOnboarding = profile.hasFinishedOnboarding
        revision = profile.revision.encoded
    }
}

extension TrainingRecord {
    init(_ training: TrainingProfile) {
        goal = training.goal.rawValue
        experience = training.experience.rawValue
        weekdays = training.weekdays.map(\.rawValue).sorted()
        equipment = training.tier.rawValue
        hasPullUpBar = training.hasPullUpBar
    }
}

extension ExerciseRecord {
    init(_ exercise: Exercise) {
        id = exercise.id
        name = exercise.name
        muscleGroup = exercise.muscleGroup.rawValue
        equipment = exercise.equipment.rawValue
        weightUnit = exercise.weightUnit?.rawValue
        defaultRestSeconds = exercise.defaultRest?.wholeSeconds
        deletedAt = exercise.deletedAt
        revision = exercise.revision.encoded
    }
}

extension RoutineRecord {
    init(_ routine: Routine) {
        id = routine.id
        name = routine.name
        category = routine.category?.rawValue
        gymProfileID = routine.gymProfileID
        versionOf = routine.versionOf
        exercises = routine.exercises.map(RoutineExerciseRecord.init)
        deletedAt = routine.deletedAt
        revision = routine.revision.encoded
    }
}

extension PlannedDayRecord {
    init(_ day: PlannedDay) {
        weekday = day.weekday.rawValue
        routineID = day.routineID
        gymProfileID = day.gymProfileID
        revision = day.revision.encoded
    }
}

extension SwitchedDayRecord {
    init(_ switched: SwitchedDay) {
        day = switched.day.encoded
        gymProfileID = switched.gymProfileID
        revision = switched.revision.encoded
    }
}

extension PlaceRecord {
    init(_ place: GymProfile) {
        id = place.id
        name = place.name
        equipment = place.equipment.map(\.rawValue).sorted()
        revision = place.revision.encoded
    }
}

extension PastScheduleRecord {
    init(_ schedule: PastSchedule) {
        weekdays = schedule.weekdays.map(\.rawValue).sorted()
        endedAt = schedule.endedAt
        utcOffsetSeconds = schedule.utcOffsetSeconds
        revision = schedule.revision.encoded
    }
}

extension RoutineExerciseRecord {
    init(_ exercise: RoutineExercise) {
        id = exercise.id
        exerciseID = exercise.exerciseID
        targetSets = exercise.targetSets
        minReps = exercise.repRange.lowerBound
        maxReps = exercise.repRange.upperBound
        targetGrams = exercise.targetWeight?.grams
        raisedAt = exercise.raisedAt
        restSeconds = exercise.rest?.wholeSeconds
        progression = exercise.progression.map {
            ProgressionRecord(
                increaseAfter: $0.increaseAfter,
                incrementGrams: $0.increment.grams,
                deloadAfter: $0.deloadAfter,
                deloadPercent: $0.deloadPercent
            )
        }
    }
}

extension WorkoutRecord {
    init(_ workout: Workout, sets: [WorkoutSet]) {
        id = workout.id
        routineID = workout.routineID
        gymProfileID = workout.gymProfileID
        startedAt = workout.startedAt
        endedAt = workout.endedAt
        utcOffsetSeconds = workout.utcOffsetSeconds
        note = workout.note
        self.sets = sets.map(SetRecord.init)
        revision = workout.revision.encoded
    }
}

extension SetRecord {
    init(_ set: WorkoutSet) {
        id = set.id
        exerciseID = set.exerciseID
        position = set.position
        kind = set.kind.rawValue
        reps = set.reps
        grams = set.weight.grams
        rpe = set.rpe
        note = set.note
        completedAt = set.completedAt
        revision = set.revision.encoded
    }
}

extension BodyWeightRecord {
    init(_ metric: BodyMetric) {
        id = metric.id
        grams = metric.weight.grams
        measuredAt = metric.measuredAt
        revision = metric.revision.encoded
    }
}

extension Duration {
    // Rests are whole seconds everywhere they are entered, so nothing is lost.
    var wholeSeconds: Int { Int(components.seconds) }
}
