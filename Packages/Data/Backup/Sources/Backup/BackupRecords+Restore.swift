import Domain
import Foundation

// Every value is checked as it is read, so a damaged or hand-edited file is rejected before
// anything is saved rather than stored half-valid.

extension ProfileRecord {
    func domainValue() throws(DataImportError) -> UserProfile {
        let profile = UserProfile(
            id: id,
            weightUnit: try Read.value(weightUnit),
            activeGymProfileID: activeGymProfileID,
            defaultRest: defaultRestSeconds.map { .seconds($0) },
            training: try training?.domainValue(),
            hasFinishedOnboarding: hasFinishedOnboarding,
            revision: try Read.revision(revision)
        )
        return try Read.valid(profile)
    }
}

extension TrainingRecord {
    func domainValue() throws(DataImportError) -> TrainingProfile {
        TrainingProfile(
            goal: try Read.value(goal),
            experience: try Read.value(experience),
            weekdays: try Read.weekdays(weekdays),
            tier: try Read.value(equipment),
            hasPullUpBar: hasPullUpBar
        )
    }
}

extension ExerciseRecord {
    func domainValue() throws(DataImportError) -> Exercise {
        let exercise = Exercise(
            id: id,
            name: name,
            muscleGroup: try Read.value(muscleGroup),
            equipment: try Read.value(equipment),
            weightUnit: try weightUnit.map { unit throws(DataImportError) in try Read.value(unit) },
            defaultRest: defaultRestSeconds.map { .seconds($0) },
            deletedAt: deletedAt,
            revision: try Read.revision(revision)
        )
        return try Read.valid(exercise)
    }
}

extension RoutineRecord {
    func domainValue() throws(DataImportError) -> Routine {
        let routine = Routine(
            id: id,
            name: name,
            exercises: try exercises.map { item throws(DataImportError) in try item.domainValue() },
            category: try category.map { name throws(DataImportError) in try Read.value(name) },
            gymProfileID: gymProfileID,
            versionOf: versionOf,
            deletedAt: deletedAt,
            revision: try Read.revision(revision)
        )
        return try Read.valid(routine)
    }
}

extension PlannedDayRecord {
    func domainValue() throws(DataImportError) -> PlannedDay {
        guard let weekday = Weekday(rawValue: weekday) else { throw .unreadable }
        return PlannedDay(
            weekday: weekday,
            routineID: routineID,
            gymProfileID: gymProfileID,
            revision: try Read.revision(revision)
        )
    }
}

extension SwitchedDayRecord {
    func domainValue() throws(DataImportError) -> SwitchedDay {
        guard let day = CalendarDay(encoded: day) else { throw .unreadable }
        return SwitchedDay(day: day, gymProfileID: gymProfileID, revision: try Read.revision(revision))
    }
}

extension PlaceRecord {
    func domainValue() throws(DataImportError) -> GymProfile {
        let place = GymProfile(
            id: id,
            name: name,
            equipment: Set(try equipment.map { item throws(DataImportError) in try Read.value(item) }),
            revision: try Read.revision(revision)
        )
        return try Read.valid(place)
    }
}

extension PastScheduleRecord {
    func domainValue() throws(DataImportError) -> PastSchedule {
        let schedule = PastSchedule(
            weekdays: try Read.weekdays(weekdays),
            endedAt: endedAt,
            utcOffsetSeconds: utcOffsetSeconds,
            revision: try Read.revision(revision)
        )
        return try Read.valid(schedule)
    }
}

extension RoutineExerciseRecord {
    func domainValue() throws(DataImportError) -> RoutineExercise {
        // Forming a range from inverted bounds traps.
        guard minReps <= maxReps else { throw .unreadable }
        return RoutineExercise(
            id: id,
            exerciseID: exerciseID,
            targetSets: targetSets,
            repRange: minReps...maxReps,
            targetWeight: try targetGrams.map { grams throws(DataImportError) in try Read.weight(grams) },
            raisedAt: raisedAt,
            rest: restSeconds.map { .seconds($0) },
            progression: try progression.map { rule throws(DataImportError) in
                ProgressionRule(
                    increaseAfter: rule.increaseAfter,
                    increment: try Read.weight(rule.incrementGrams),
                    deloadAfter: rule.deloadAfter,
                    deloadPercent: rule.deloadPercent
                )
            }
        )
    }
}

extension WorkoutRecord {
    func domainValue() throws(DataImportError) -> (workout: Workout, sets: [WorkoutSet]) {
        let workout = Workout(
            id: id,
            routineID: routineID,
            gymProfileID: gymProfileID,
            startedAt: startedAt,
            endedAt: endedAt,
            utcOffsetSeconds: utcOffsetSeconds,
            note: note,
            revision: try Read.revision(revision)
        )
        let sets = try sets.map { set throws(DataImportError) in try Read.valid(try set.domainValue(workout: id)) }
        return (try Read.valid(workout), sets)
    }
}

extension SetRecord {
    func domainValue(workout: UUID) throws(DataImportError) -> WorkoutSet {
        WorkoutSet(
            id: id,
            workoutID: workout,
            exerciseID: exerciseID,
            position: position,
            kind: try Read.value(kind),
            reps: reps,
            weight: try Read.weight(grams),
            rpe: rpe,
            note: note,
            completedAt: completedAt,
            revision: try Read.revision(revision)
        )
    }
}

extension BodyWeightRecord {
    func domainValue() throws(DataImportError) -> BodyMetric {
        let metric = BodyMetric(
            id: id,
            weight: try Read.weight(grams),
            measuredAt: measuredAt,
            revision: try Read.revision(revision)
        )
        return try Read.valid(metric)
    }
}

extension BackupRecords {
    /// Routines, My Week and places, which are restored in one save.
    func plan() throws(DataImportError) -> PlanChanges {
        PlanChanges(
            routines: try routines.map { record throws(DataImportError) in try record.domainValue() },
            days: try plannedDays.map { record throws(DataImportError) in try record.domainValue() },
            switchedDays: try switchedDays.map { record throws(DataImportError) in try record.domainValue() },
            places: try places.map { record throws(DataImportError) in try record.domainValue() }
        )
    }
}

private enum Read {
    static func value<Value: RawRepresentable<String>>(_ raw: String) throws(DataImportError) -> Value {
        guard let value = Value(rawValue: raw) else { throw .unreadable }
        return value
    }

    static func weekdays(_ days: [Int]) throws(DataImportError) -> Set<Weekday> {
        Set(
            try days.map { day throws(DataImportError) in
                guard let weekday = Weekday(rawValue: day) else { throw .unreadable }
                return weekday
            }
        )
    }

    static func weight(_ grams: Int) throws(DataImportError) -> Weight {
        guard let weight = Weight(grams: grams) else { throw .unreadable }
        return weight
    }

    static func revision(_ encoded: String) throws(DataImportError) -> HybridTimestamp {
        guard let revision = HybridTimestamp(encoded: encoded) else { throw .unreadable }
        return revision
    }

    static func valid<Record: Validatable>(_ record: Record) throws(DataImportError) -> Record {
        do {
            try record.validate()
        } catch {
            throw .unreadable
        }
        return record
    }
}
