import Foundation

/// A version of a routine suggested for a place that lacks some of its equipment, for the person
/// to review before it is saved. Each exercise that can't be done there has a similar one for the
/// same muscle in its spot.
public struct PlaceVersion: Sendable {
    /// One exercise the place has no equipment for.
    public struct Replacement: Identifiable, Sendable {
        /// The entry of the original routine.
        public let entry: RoutineExercise
        /// Exercises for the same muscle that the place has equipment for, most similar first.
        public let options: [Exercise]
        /// The exercise to do instead; `nil` leaves the entry out.
        public var choice: UUID?

        /// Identified by the entry it replaces.
        public var id: UUID { entry.id }
    }

    /// The routine it is a version of.
    public let original: Routine
    /// The place it is for.
    public let place: GymProfile
    /// The exercises to replace, in routine order; empty when the place has everything.
    public var replacements: [Replacement]

    /// Suggests how to do `original` at `place`. No exercise is suggested twice.
    public init(of original: Routine, at place: GymProfile, in catalog: ExerciseCatalog) {
        self.original = original
        self.place = place
        let missing = original.exercises.filter { entry in
            catalog[entry.exerciseID].map { !place.hasEquipment(for: $0) } ?? false
        }
        var used = Set(original.exercises.map(\.exerciseID))
        replacements = missing.map { entry in
            let options = catalog.alternatives(to: entry.exerciseID).filter {
                place.hasEquipment(for: $0) && !used.contains($0.id)
            }
            if let choice = options.first?.id { used.insert(choice) }
            return Replacement(entry: entry, options: options, choice: options.first?.id)
        }
    }

    /// Whether anything is left to do once the replacements are made.
    public var hasExercises: Bool {
        original.exercises.count > replacements.count { $0.choice == nil }
    }

    /// The version to save. Targets carry over, but a replacement starts without the original's
    /// weight and rest, which don't fit another exercise.
    public func routine(makeID: () -> UUID, revision: HybridTimestamp) -> Routine {
        let choices = Dictionary(replacements.map { ($0.id, $0.choice) }) { first, _ in first }
        let exercises = original.exercises.compactMap { entry -> RoutineExercise? in
            guard let choice = choices[entry.id] else { return entry.copy(id: makeID()) }
            return choice.map { exerciseID in
                RoutineExercise(
                    id: makeID(),
                    exerciseID: exerciseID,
                    targetSets: entry.targetSets,
                    repRange: entry.repRange
                )
            }
        }
        return Routine(
            id: makeID(),
            name: original.name,
            exercises: exercises,
            gymProfileID: place.id,
            versionOf: original.id,
            revision: revision
        )
    }
}

extension GymProfile {
    /// Whether `exercise` can be done here; bodyweight exercises can be done anywhere.
    func hasEquipment(for exercise: Exercise) -> Bool {
        exercise.equipment == .bodyweight || equipment.contains(exercise.equipment)
    }
}

extension ExerciseCatalog {
    /// Live exercises for the same muscle as `exerciseID`, most similar first: an isolation
    /// exercise for another one, then the most words shared between the names, then one with weights.
    func alternatives(to exerciseID: UUID) -> [Exercise] {
        guard let current = self[exerciseID] else { return [] }
        let isIsolation = ExerciseLibrary.isIsolation(exerciseID)
        let words = current.nameWords
        let ranked = all.filter { $0.muscleGroup == current.muscleGroup && $0.deletedAt == nil && $0.id != exerciseID }
            .enumerated()
            .map { index, exercise in
                (
                    exercise: exercise,
                    rank: (
                        ExerciseLibrary.isIsolation(exercise.id) == isIsolation ? 0 : 1,
                        -words.intersection(exercise.nameWords).count,
                        exercise.equipment == .bodyweight ? 1 : 0,
                        index
                    )
                )
            }
        return ranked.sorted { $0.rank < $1.rank }.map(\.exercise)
    }
}

extension Exercise {
    var nameWords: Set<String> {
        Set(name.lowercased().split { !$0.isLetter }.map(String.init))
    }
}

extension RoutineExercise {
    func copy(id: UUID) -> Self {
        Self(
            id: id,
            exerciseID: exerciseID,
            targetSets: targetSets,
            repRange: repRange,
            targetWeight: targetWeight,
            raisedAt: raisedAt,
            rest: rest,
            progression: progression
        )
    }
}
