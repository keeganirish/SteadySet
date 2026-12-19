import Domain
import Foundation

extension WorkoutLogModel {
    /// Checks off a set, or unchecks it. Checking one off during a workout starts the rest for
    /// its exercise.
    public func toggleCompletion(of setID: UUID) async {
        guard var set = setList.sets.first(where: { $0.id == setID }) else { return }
        set.completedAt = set.completedAt == nil ? dependencies.now() : nil
        guard await commit(set) else { return }
        if set.completedAt != nil, isActive {
            startRest(after: set)
        }
    }

    /// Sets the weight, typed in the exercise's unit.
    public func updateWeight(of setID: UUID, to value: Double) async {
        guard var set = setList.sets.first(where: { $0.id == setID }) else { return }
        guard let weight = Weight(value, unit(of: set.exerciseID)) else {
            failure = .invalidValue
            return
        }
        set.weight = weight
        await commit(set)
    }

    /// Sets the rep count.
    public func updateReps(of setID: UUID, to reps: Int) async {
        guard var set = setList.sets.first(where: { $0.id == setID }) else { return }
        set.reps = reps
        do {
            try set.validate()
        } catch {
            failure = .invalidValue
            return
        }
        await commit(set)
    }

    /// Adds a copy of the exercise's last set, ready to check off.
    public func repeatLastSet(of exerciseID: UUID) async {
        let previous = setList
        let revision = await dependencies.revisions.next()
        let changed = setList.repeatLastSet(of: exerciseID, id: dependencies.makeID(), revision: revision)
        await commit(changed, reverting: previous)
    }

    // Below RPE 6 a working set tells little; half steps match how lifters usually rate.
    private static let easiestRating = 6.0
    private static let hardestRating = 10.0
    private static let ratingStep = 0.5

    /// Effort ratings offered for a set, from an easy feel to all-out.
    public static let effortRatings = Array(stride(from: easiestRating, through: hardestRating, by: ratingStep))

    /// Rates how hard a set was, as RPE from 1 to 10, or clears the rating with `nil`.
    public func updateEffort(of setID: UUID, to rpe: Double?) async {
        guard var set = setList.sets.first(where: { $0.id == setID }) else { return }
        set.rpe = rpe
        do {
            try set.validate()
        } catch {
            failure = .invalidValue
            return
        }
        await commit(set)
    }

    /// Sets the note on a set; blank text removes it.
    public func updateNote(of setID: UUID, to text: String) async {
        guard var set = setList.sets.first(where: { $0.id == setID }) else { return }
        set.note = Self.note(from: text)
        do {
            try set.validate()
        } catch {
            failure = .invalidValue
            return
        }
        await commit(set)
    }

    /// Sets the workout's note; blank text removes it.
    public func updateWorkoutNote(to text: String) async {
        guard var updated = workout, updated.note != Self.note(from: text) else { return }
        updated.note = Self.note(from: text)
        do {
            try updated.validate()
        } catch {
            failure = .invalidValue
            return
        }
        updated.revision = await dependencies.revisions.next()
        do {
            try await dependencies.workouts.save(updated, sets: [])
            workout = updated
        } catch {
            failure = .saveFailed
        }
    }

    private static func note(from text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Warm-ups that ramp to the first working set of `exerciseID`. Empty once the exercise has
    /// warm-ups or a checked-off set, or when its weight is too light to need any.
    public func warmUps(for exerciseID: UUID) -> [WarmUpSet] {
        let sets = setList.sets.filter { $0.exerciseID == exerciseID }
        guard !sets.contains(where: { $0.kind == .warmUp || $0.completedAt != nil }),
            let working = sets.first
        else { return [] }
        return WarmUp.sets(to: working.weight, unit: unit(of: exerciseID), isBarbell: isBarbell(exerciseID))
    }

    /// Adds the suggested warm-ups before the exercise's working sets.
    public func addWarmUps(to exerciseID: UUID) async {
        guard let workoutID = workout?.id else { return }
        let previous = setList
        let revision = await dependencies.revisions.next()
        let warmUps = warmUps(for: exerciseID).map { warmUp in
            WorkoutSet(
                id: dependencies.makeID(),
                workoutID: workoutID,
                exerciseID: exerciseID,
                position: 0,
                kind: .warmUp,
                reps: warmUp.reps,
                weight: warmUp.weight,
                revision: revision
            )
        }
        let changed = setList.insertFirst(warmUps, revision: revision)
        await commit(changed, reverting: previous)
    }

    /// Removes a set from the workout.
    public func removeSet(_ setID: UUID) async {
        let previous = setList
        let revision = await dependencies.revisions.next()
        let changed = setList.remove(setID, at: dependencies.now(), revision: revision)
        await commit(changed, reverting: previous)
    }

    private func startRest(after set: WorkoutSet) {
        let exercise = catalog[set.exerciseID]
        let entry = routine?.exercises.first { $0.exerciseID == set.exerciseID }
        let fallback = dependencies.preferences().rest
        rest.start(entry?.rest(for: exercise, default: fallback) ?? exercise?.defaultRest ?? fallback)
    }

    @discardableResult
    private func commit(_ set: WorkoutSet) async -> Bool {
        let previous = setList
        var revised = set
        revised.revision = await dependencies.revisions.next()
        setList.replace(revised)
        return await commit([revised], reverting: previous)
    }

    /// Saves `changed` in one transaction, or puts the list back as it was so the screen never
    /// shows a set that isn't stored.
    @discardableResult
    func commit(_ changed: [WorkoutSet], reverting previous: SetList) async -> Bool {
        guard let workout, !changed.isEmpty else { return false }
        do {
            try await dependencies.workouts.save(workout, sets: changed)
            return true
        } catch {
            setList = previous
            failure = .saveFailed
            return false
        }
    }
}
