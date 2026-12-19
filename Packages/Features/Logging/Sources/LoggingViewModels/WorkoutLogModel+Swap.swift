import Domain
import Foundation

extension WorkoutLogModel {
    /// Exercises for the same muscle group as `exerciseID`, for when its equipment is taken.
    /// Exercises already in the workout and deleted ones are left out.
    public func alternatives(to exerciseID: UUID) -> [Exercise] {
        guard let current = catalog[exerciseID] else { return [] }
        let inWorkout = Set(setList.sets.map(\.exerciseID))
        return catalog.all.filter {
            $0.muscleGroup == current.muscleGroup && $0.deletedAt == nil && !inWorkout.contains($0.id)
        }
    }

    /// Moves the working sets of `exerciseID` still to do over to `replacement`, prefilled from
    /// its last session. Checked-off sets stay logged under the original, and its unchecked
    /// warm-ups are removed because their weights were worked out for the original.
    public func swap(_ exerciseID: UUID, for replacement: Exercise) async {
        let lastTime: [WorkoutSet]
        do {
            lastTime = try await lastSession(of: replacement.id)
        } catch {
            failure = .loadFailed
            return
        }
        catalog = catalog.adding(replacement)
        lastSessions[replacement.id] = lastTime
        let templates = lastTime.filter { $0.kind == .working }
        let previous = setList
        let revision = await dependencies.revisions.next()
        let isPending = { (set: WorkoutSet) in set.exerciseID == exerciseID && set.completedAt == nil }
        var changed: [WorkoutSet] = []
        for set in setList.sets where isPending(set) && set.kind != .working {
            changed = Self.merging(setList.remove(set.id, at: dependencies.now(), revision: revision), into: changed)
        }
        for (index, set) in setList.sets.filter(isPending).enumerated() {
            var moved = set
            let template = templates.indices.contains(index) ? templates[index] : templates.last
            moved.exerciseID = replacement.id
            moved.reps = template?.reps ?? set.reps
            moved.weight = template?.weight ?? .zero
            moved.revision = revision
            setList.replace(moved)
            changed = Self.merging([moved], into: changed)
        }
        await commit(changed, reverting: previous)
    }
}
