import Foundation

/// A friend's workouts as records for this phone, ready to preview and then save together.
///
/// Every new record gets an ID made here, so a link can add to what the person has but never
/// overwrite or delete it.
public struct ReceivedWorkouts: Sendable {
    /// Exercises the friend added that this phone doesn't have yet.
    public private(set) var newExercises: [Exercise] = []
    /// One for each shared routine, in the order sent.
    public private(set) var routines: [ReceivedRoutine] = []
    private var catalog: ExerciseCatalog

    /// Matches `shared` with `owned`, the person's routines, and with the exercises in `catalog`.
    public init(
        _ shared: SharedWorkouts,
        owned: [Routine],
        catalog: ExerciseCatalog,
        revision: HybridTimestamp,
        makeID: () -> UUID
    ) {
        self.catalog = catalog
        var known = owned.filter { $0.deletedAt == nil }
        for incoming in shared.routines {
            var routine = Routine(
                id: makeID(),
                name: incoming.name,
                exercises: incoming.exercises.map { entry(for: $0, revision: revision, makeID: makeID) },
                revision: revision
            )
            if let match = known.first(where: { isCopy($0, of: routine) }) {
                let isNew = !owned.contains { $0.id == match.id }
                routines.append(ReceivedRoutine(routine: match, weekdays: incoming.weekdays, isNew: isNew))
            } else {
                routine.name = routine.name.numbered(toDifferFrom: known.map(\.name))
                known.append(routine)
                routines.append(ReceivedRoutine(routine: routine, weekdays: incoming.weekdays, isNew: true))
            }
        }
    }

    private mutating func entry(
        for shared: SharedExercise,
        revision: HybridTimestamp,
        makeID: () -> UUID
    ) -> RoutineExercise {
        let exerciseID = exerciseID(for: shared.movement, revision: revision, makeID: makeID)
        // A rest equal to the exercise's own stays linked to it, so later changes there still apply.
        let rest = shared.rest == catalog[exerciseID]?.defaultRest ? nil : shared.rest
        return RoutineExercise(
            id: makeID(),
            exerciseID: exerciseID,
            targetSets: shared.targetSets,
            repRange: shared.repRange,
            rest: rest
        )
    }

    private mutating func exerciseID(
        for movement: SharedMovement,
        revision: HybridTimestamp,
        makeID: () -> UUID
    ) -> UUID {
        switch movement {
        case .builtIn(let id):
            return id
        case .custom(let custom):
            if let owned = catalog.all.first(where: { $0.deletedAt == nil && custom.describes($0) }) {
                return owned.id
            }
            let exercise = Exercise(
                id: makeID(),
                name: custom.name,
                muscleGroup: custom.muscleGroup,
                equipment: custom.equipment,
                revision: revision
            )
            newExercises.append(exercise)
            catalog = catalog.adding(exercise)
            return exercise.id
        }
    }

    /// Whether `routine` is what saving `received` would add, perhaps under a number from last time.
    private func isCopy(_ routine: Routine, of received: Routine) -> Bool {
        routine.name.isNumbered(from: received.name)
            && SharedRoutine(routine, in: catalog).exercises == SharedRoutine(received, in: catalog).exercises
    }
}

/// A shared routine matched with this phone's records.
public struct ReceivedRoutine: Sendable {
    /// The routine to save, or the person's own if they already have the same one.
    public let routine: Routine
    /// The days the friend does it on.
    public let weekdays: Set<Weekday>
    /// Whether it still has to be saved.
    public let isNew: Bool

    /// Pairs `routine` with the friend's days.
    public init(routine: Routine, weekdays: Set<Weekday>, isNew: Bool) {
        self.routine = routine
        self.weekdays = weekdays
        self.isNew = isNew
    }
}

extension CustomMovement {
    func describes(_ exercise: Exercise) -> Bool {
        name.lowercased() == exercise.name.lowercased() && muscleGroup == exercise.muscleGroup
            && equipment == exercise.equipment
    }
}

extension String {
    private static let firstCopy = 2

    /// This name, with the lowest number from 2 that no name in `taken` has when it is taken itself.
    func numbered(toDifferFrom taken: [String]) -> String {
        let taken = Set(taken.map { $0.lowercased() })
        var candidate = self
        var number = Self.firstCopy
        while taken.contains(candidate.lowercased()) {
            let suffix = " \(number)"
            candidate = prefix(Limits.nameLength.upperBound - suffix.count) + suffix
            number += 1
        }
        return candidate
    }

    /// Whether this is `name`, or `name` followed by a number.
    func isNumbered(from name: String) -> Bool {
        let own = lowercased()
        let name = name.lowercased()
        return own == name || own.hasPrefix(name + " ") && Int(own.dropFirst(name.count + 1)) != nil
    }
}
