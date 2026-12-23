import Domain
import Foundation

extension ExerciseEntity {
    convenience init(_ exercise: Exercise) {
        self.init(id: exercise.id, name: exercise.name, muscleGroup: "", equipment: "", revision: "")
        update(from: exercise)
    }

    func update(from exercise: Exercise) {
        name = exercise.name
        muscleGroup = exercise.muscleGroup.rawValue
        equipment = exercise.equipment.rawValue
        weightUnit = exercise.weightUnit?.rawValue
        defaultRestSeconds = exercise.defaultRest?.wholeSeconds
        deletedAt = exercise.deletedAt
        revision = exercise.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> Exercise {
        Exercise(
            id: id,
            name: name,
            muscleGroup: try Column.decode(muscleGroup, as: MuscleGroup.self, record: id),
            equipment: try Column.decode(equipment, as: Equipment.self, record: id),
            weightUnit: try Column.decodeIfPresent(weightUnit, as: WeightUnit.self, record: id),
            defaultRest: defaultRestSeconds.map { .seconds($0) },
            deletedAt: deletedAt,
            revision: try Column.revision(revision, record: id)
        )
    }
}

extension RoutineEntity {
    convenience init(_ routine: Routine) throws(PersistenceError) {
        self.init(id: routine.id, name: routine.name, exercises: Data(), revision: "")
        try update(from: routine)
    }

    func update(from routine: Routine) throws(PersistenceError) {
        name = routine.name
        exercises = try StoredRoutineExercise.encode(routine.exercises)
        weekdays = WeekdayMask.encode(routine.weekdays)
        category = routine.category?.rawValue
        gymProfileID = routine.gymProfileID
        versionOf = routine.versionOf
        deletedAt = routine.deletedAt
        revision = routine.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> Routine {
        Routine(
            id: id,
            name: name,
            exercises: try StoredRoutineExercise.decode(exercises, routine: id),
            weekdays: WeekdayMask.decode(weekdays),
            category: try Column.decodeIfPresent(category, as: RoutineCategory.self, record: id),
            gymProfileID: gymProfileID,
            versionOf: versionOf,
            deletedAt: deletedAt,
            revision: try Column.revision(revision, record: id)
        )
    }
}

extension PastScheduleEntity {
    convenience init(_ schedule: PastSchedule) {
        self.init(
            revision: schedule.revision.encoded,
            weekdays: WeekdayMask.encode(schedule.weekdays),
            endedAt: schedule.endedAt,
            utcOffsetSeconds: schedule.utcOffsetSeconds
        )
    }

    func domainValue() throws(PersistenceError) -> PastSchedule {
        guard let revision = HybridTimestamp(encoded: revision) else { throw .storeFailed }
        return PastSchedule(
            weekdays: WeekdayMask.decode(weekdays),
            endedAt: endedAt,
            utcOffsetSeconds: utcOffsetSeconds,
            revision: revision
        )
    }
}

/// The JSON shape of a routine's exercises. Frozen with `SchemaV1`: renaming a key here would
/// make every saved routine unreadable, so changes go through a schema migration.
private struct StoredRoutineExercise: Codable {
    struct Progression: Codable {
        var increaseAfter: Int
        var incrementGrams: Int
        var deloadAfter: Int
        var deloadPercent: Int
    }

    var id: UUID
    var exerciseID: UUID
    var targetSets: Int
    var minReps: Int
    var maxReps: Int
    var targetGrams: Int?
    var raisedAt: Date?
    var restSeconds: Int?
    var progression: Progression?

    static func encode(_ exercises: [RoutineExercise]) throws(PersistenceError) -> Data {
        let encoder = JSONEncoder()
        // Stable bytes for equal routines, so an unchanged routine never looks edited.
        encoder.outputFormatting = .sortedKeys
        do {
            return try encoder.encode(exercises.map(Self.init))
        } catch {
            throw .storeFailed
        }
    }

    static func decode(_ data: Data, routine id: UUID) throws(PersistenceError) -> [RoutineExercise] {
        let stored: [Self]
        do {
            stored = try JSONDecoder().decode([Self].self, from: data)
        } catch {
            throw .corruptRecord(id: id)
        }
        return try stored.map { exercise throws(PersistenceError) in try exercise.domainValue(routine: id) }
    }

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
            Progression(
                increaseAfter: $0.increaseAfter,
                incrementGrams: $0.increment.grams,
                deloadAfter: $0.deloadAfter,
                deloadPercent: $0.deloadPercent
            )
        }
    }

    private func domainValue(routine: UUID) throws(PersistenceError) -> RoutineExercise {
        // Forming a range from inverted bounds traps, so a damaged row is reported instead.
        guard minReps <= maxReps else { throw .corruptRecord(id: routine) }
        return RoutineExercise(
            id: id,
            exerciseID: exerciseID,
            targetSets: targetSets,
            repRange: minReps...maxReps,
            targetWeight: try targetGrams.map { grams throws(PersistenceError) in
                try Column.weight(grams, record: routine)
            },
            raisedAt: raisedAt,
            rest: restSeconds.map { .seconds($0) },
            progression: try progression.map { rule throws(PersistenceError) in
                ProgressionRule(
                    increaseAfter: rule.increaseAfter,
                    increment: try Column.weight(rule.incrementGrams, record: routine),
                    deloadAfter: rule.deloadAfter,
                    deloadPercent: rule.deloadPercent
                )
            }
        )
    }
}

/// One bit per weekday, bit 0 for Sunday, so a schedule is a single column on the server too.
enum WeekdayMask {
    static func encode(_ days: Set<Weekday>) -> Int {
        days.reduce(0) { $0 | 1 << ($1.rawValue - 1) }
    }

    static func decode(_ mask: Int) -> Set<Weekday> {
        Set(Weekday.allCases.filter { mask & 1 << ($0.rawValue - 1) != 0 })
    }
}
