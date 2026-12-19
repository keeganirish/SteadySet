import Foundation

/// Working sets done for one muscle group, for the summary's weekly sets-per-muscle card.
public struct MuscleSets: Equatable, Sendable {
    /// The muscle group.
    public let muscle: MuscleGroup
    /// Checked-off working sets of exercises in that group.
    public let sets: Int

    /// Checked-off working sets in `sets` per muscle group, most first, ties in ``MuscleGroup`` order.
    /// Groups with no sets, and sets of exercises missing from `muscles`, are left out.
    public static func tally(_ sets: [WorkoutSet], muscles: [UUID: MuscleGroup]) -> [Self] {
        var counts: [MuscleGroup: Int] = [:]
        for set in sets where set.kind != .warmUp && set.completedAt != nil && set.deletedAt == nil {
            guard let muscle = muscles[set.exerciseID] else { continue }
            counts[muscle, default: 0] += 1
        }
        return MuscleGroup.allCases
            .compactMap { muscle in counts[muscle].map { Self(muscle: muscle, sets: $0) } }
            .sorted { $0.sets > $1.sets }
    }
}
