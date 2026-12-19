import Foundation

/// The live sets of one exercise within a workout, in logging order.
public struct ExerciseSets: Identifiable, Equatable, Sendable {
    /// The exercise performed.
    public let exerciseID: UUID
    /// Its sets, in logging order.
    public let sets: [WorkoutSet]

    /// Identified by exercise, since a workout lists each exercise once.
    public var id: UUID { exerciseID }
}

/// The sets of one workout, kept in logging order, with the edits the logging screen makes.
///
/// Every edit returns the sets whose stored rows changed, already re-revisioned, so the caller
/// saves exactly those and a crash can't leave positions half-renumbered.
public struct SetList: Equatable, Sendable {
    /// Live sets ordered by position.
    public private(set) var sets: [WorkoutSet]

    /// Orders `sets` by position and drops deleted ones.
    public init(_ sets: [WorkoutSet]) {
        self.sets = sets.filter { $0.deletedAt == nil }.sorted { $0.position < $1.position }
    }

    /// Sets grouped by exercise, in the order each exercise was first logged.
    public var exercises: [ExerciseSets] {
        var order: [UUID] = []
        var byExercise: [UUID: [WorkoutSet]] = [:]
        for set in sets {
            if byExercise[set.exerciseID] == nil { order.append(set.exerciseID) }
            byExercise[set.exerciseID, default: []].append(set)
        }
        return order.map { ExerciseSets(exerciseID: $0, sets: byExercise[$0, default: []]) }
    }

    /// Replaces the stored copy of `set`, matched by ID.
    public mutating func replace(_ set: WorkoutSet) {
        guard let index = sets.firstIndex(where: { $0.id == set.id }) else { return }
        sets[index] = set
    }

    /// Adds `set` straight after the last set of its exercise, or at the end for a new exercise.
    @discardableResult
    public mutating func insert(_ set: WorkoutSet, revision: HybridTimestamp) -> [WorkoutSet] {
        let index = sets.lastIndex { $0.exerciseID == set.exerciseID }.map { $0 + 1 } ?? sets.endIndex
        sets.insert(set, at: index)
        return renumber(revision: revision, alwaysIncluding: [set.id])
    }

    /// Adds `newSets`, all of one exercise, before that exercise's first set, as warm-ups go.
    @discardableResult
    public mutating func insertFirst(_ newSets: [WorkoutSet], revision: HybridTimestamp) -> [WorkoutSet] {
        guard let exerciseID = newSets.first?.exerciseID else { return [] }
        let index = sets.firstIndex { $0.exerciseID == exerciseID } ?? sets.endIndex
        sets.insert(contentsOf: newSets, at: index)
        return renumber(revision: revision, alwaysIncluding: Set(newSets.map(\.id)))
    }

    /// Adds a copy of the last set of `exerciseID`, unchecked, ready to log again.
    @discardableResult
    public mutating func repeatLastSet(of exerciseID: UUID, id: UUID, revision: HybridTimestamp) -> [WorkoutSet] {
        guard let last = sets.last(where: { $0.exerciseID == exerciseID }) else { return [] }
        let copy = WorkoutSet(
            id: id,
            workoutID: last.workoutID,
            exerciseID: exerciseID,
            position: last.position,
            kind: last.kind,
            reps: last.reps,
            weight: last.weight,
            revision: revision
        )
        return insert(copy, revision: revision)
    }

    /// Moves the exercises at `source` in ``exercises``, with all their sets, to before
    /// `destination`, as a list reorder reports it.
    @discardableResult
    public mutating func moveExercises(
        from source: IndexSet,
        to destination: Int,
        revision: HybridTimestamp
    ) -> [WorkoutSet] {
        let groups = exercises
        let moving = source.map { groups[$0] }
        var staying = groups.enumerated().filter { !source.contains($0.offset) }.map(\.element)
        staying.insert(contentsOf: moving, at: destination - source.count { $0 < destination })
        sets = staying.flatMap(\.sets)
        return renumber(revision: revision, alwaysIncluding: [])
    }

    /// Soft-deletes a set and closes the gap it leaves.
    @discardableResult
    public mutating func remove(_ id: UUID, at date: Date, revision: HybridTimestamp) -> [WorkoutSet] {
        guard let index = sets.firstIndex(where: { $0.id == id }) else { return [] }
        var removed = sets.remove(at: index)
        removed.deletedAt = date
        removed.revision = revision
        return [removed] + renumber(revision: revision, alwaysIncluding: [])
    }

    private mutating func renumber(revision: HybridTimestamp, alwaysIncluding ids: Set<UUID>) -> [WorkoutSet] {
        var changed: [WorkoutSet] = []
        for index in sets.indices where sets[index].position != index || ids.contains(sets[index].id) {
            sets[index].position = index
            sets[index].revision = revision
            changed.append(sets[index])
        }
        return changed
    }
}
