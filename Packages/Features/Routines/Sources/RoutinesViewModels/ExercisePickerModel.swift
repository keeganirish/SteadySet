import Domain
import Foundation
import Observation

/// Exercises of one muscle group, as the picker lists them.
public struct ExerciseSection: Identifiable, Sendable {
    /// The group's muscle.
    public let muscleGroup: MuscleGroup
    /// Matching exercises, built-ins first.
    public let exercises: [Exercise]

    /// One section per muscle group.
    public var id: MuscleGroup { muscleGroup }
}

/// Finds an exercise by name, muscle and equipment, or creates or edits the person's own.
@MainActor
@Observable
public final class ExercisePickerModel: Identifiable {
    /// Search text; matches anywhere in the name, ignoring case and accents.
    public var query = ""
    /// Shows only exercises needing this equipment, when set.
    public var equipment: Equipment?
    /// The last error, until the screen shows it and clears it.
    public var failure: RoutinesFailure?

    private var catalog = ExerciseCatalog([])
    private let dependencies: RoutinesDependencies

    /// A picker over the exercises in `dependencies`' store.
    public init(dependencies: RoutinesDependencies) {
        self.dependencies = dependencies
    }

    /// Matching exercises grouped by muscle, in body order; empty groups are left out.
    public var sections: [ExerciseSection] {
        let matching = catalog.all.filter { exercise in
            exercise.deletedAt == nil
                && (equipment.map { exercise.equipment == $0 } ?? true)
                && (query.isEmpty || exercise.name.localizedStandardContains(query))
        }
        let byMuscle = Dictionary(grouping: matching, by: \.muscleGroup)
        return MuscleGroup.allCases.compactMap { muscle in
            byMuscle[muscle].map { ExerciseSection(muscleGroup: muscle, exercises: $0) }
        }
    }

    /// Reads every exercise.
    public func load() async {
        do {
            catalog = try await ExerciseCatalog.load(from: dependencies.exercises)
        } catch {
            failure = .loadFailed
        }
    }

    /// Whether the person made `exercise`, so it can be edited; built-ins can't.
    public func isOwn(_ exercise: Exercise) -> Bool {
        !ExerciseLibrary.contains(exercise.id)
    }

    /// Stores a new exercise of the person's own and returns it, or `nil` if it couldn't be saved.
    public func create(name: String, muscleGroup: MuscleGroup, equipment: Equipment) async -> Exercise? {
        let exercise = Exercise(
            id: dependencies.makeID(),
            name: name,
            muscleGroup: muscleGroup,
            equipment: equipment,
            revision: await dependencies.revisions.next()
        )
        return await save(exercise)
    }

    /// Saves new details for one of the person's exercises and returns it, or `nil` if it
    /// couldn't be saved. Routines and past workouts refer to it by ID, so they follow the change.
    public func update(
        _ exercise: Exercise,
        name: String,
        muscleGroup: MuscleGroup,
        equipment: Equipment
    ) async -> Exercise? {
        var changed = exercise
        changed.name = name
        changed.muscleGroup = muscleGroup
        changed.equipment = equipment
        changed.revision = await dependencies.revisions.next()
        return await save(changed)
    }

    /// Deletes one of the person's exercises: it leaves the picker and every routine, while past
    /// workouts and records keep showing it by name. Returns whether every change was saved.
    @discardableResult
    public func remove(_ exercise: Exercise) async -> Bool {
        do {
            for var routine in try await dependencies.routines.routines()
            where routine.exercises.contains(where: { $0.exerciseID == exercise.id }) {
                routine.exercises.removeAll { $0.exerciseID == exercise.id }
                routine.revision = await dependencies.revisions.next()
                try await dependencies.routines.save(routine)
            }
        } catch {
            failure = .saveFailed
            return false
        }
        var deleted = exercise
        deleted.deletedAt = dependencies.now()
        deleted.revision = await dependencies.revisions.next()
        return await save(deleted) != nil
    }

    private func save(_ exercise: Exercise) async -> Exercise? {
        var trimmed = exercise
        trimmed.name = exercise.name.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await dependencies.exercises.save(trimmed)
        } catch {
            failure = .saveFailed
            return nil
        }
        catalog = catalog.adding(trimmed)
        return trimmed
    }
}
