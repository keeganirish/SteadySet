/// A best-ever result for one exercise.
public enum PersonalRecord: CaseIterable, Sendable {
    case heaviestWeight
    case mostRepsAtWeight
    case estimatedOneRepMax
    case setVolume
}

extension PersonalRecord {
    /// The records `set` beats compared with every earlier set of the same exercise.
    ///
    /// A record needs something to beat: the first set of an exercise, or the first at a new
    /// weight for reps, sets none, so every first attempt isn't celebrated. Warm-ups, deleted sets
    /// and sets not yet checked off never count, on either side of the comparison.
    public static func achieved(by set: WorkoutSet, comparedWith history: [WorkoutSet]) -> Set<Self> {
        guard counts(set) else { return [] }
        let earlier = history.filter { $0.id != set.id && $0.exerciseID == set.exerciseID && counts($0) }

        var records: Set<Self> = []
        if let heaviest = earlier.map(\.weight).max(), set.weight > heaviest {
            records.insert(.heaviestWeight)
        }
        if let mostReps = earlier.filter({ $0.weight == set.weight }).map(\.reps).max(), set.reps > mostReps {
            records.insert(.mostRepsAtWeight)
        }
        if let estimate = set.estimatedOneRepMax, let best = earlier.compactMap(\.estimatedOneRepMax).max(),
            estimate > best
        {
            records.insert(.estimatedOneRepMax)
        }
        if let best = earlier.map(\.volumeInGrams).max(), set.volumeInGrams > best {
            records.insert(.setVolume)
        }
        return records
    }

    private static func counts(_ set: WorkoutSet) -> Bool {
        set.kind != .warmUp && set.deletedAt == nil && set.completedAt != nil
    }
}
