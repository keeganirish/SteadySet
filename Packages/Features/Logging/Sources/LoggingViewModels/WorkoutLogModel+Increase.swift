import Domain
import Foundation

extension WorkoutLogModel {
    /// Raises the exercise's sets still to do by `step`, and its planned weight in the routine,
    /// so next session starts from the new weight too.
    public func applyIncrease(_ step: Weight, to exerciseID: UUID) async {
        guard let increase = increases[exerciseID], let raised = increase.raised(by: step) else { return }
        let previous = setList
        let revision = await dependencies.revisions.next()
        var changed: [WorkoutSet] = []
        let toRaise = setList.sets.filter { $0.exerciseID == exerciseID && $0.completedAt == nil && $0.weight < raised }
        for var set in toRaise {
            set.weight = raised
            set.revision = revision
            setList.replace(set)
            changed.append(set)
        }
        if !changed.isEmpty {
            guard await commit(changed, reverting: previous) else { return }
        }
        increases[exerciseID] = nil
        guard var updated = routine else { return }
        let raisedAt = dependencies.now()
        for index in updated.exercises.indices where updated.exercises[index].exerciseID == exerciseID {
            updated.exercises[index].targetWeight = raised
            updated.exercises[index].raisedAt = raisedAt
        }
        updated.revision = revision
        routine = updated
        await save(updated)
    }

    /// Keeps the current weight for the rest of this workout.
    public func dismissIncrease(for exerciseID: UUID) {
        increases[exerciseID] = nil
    }

    /// Hides the harder-variation suggestion for the rest of this workout.
    public func dismissHarderVariation(for exerciseID: UUID) {
        harderVariations.remove(exerciseID)
    }
}
