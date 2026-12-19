import Foundation

/// One finished workout's results for one exercise: a point on that exercise's progress charts.
public struct ExerciseSession: Equatable, Sendable {
    /// When the workout started.
    public let date: Date
    /// The heaviest weight lifted.
    public let topWeight: Weight
    /// The best estimated one-rep max, or `nil` if no set could be estimated.
    public let estimatedOneRepMax: Weight?
    /// Weight times reps over every set, in gram-reps.
    public let volumeInGrams: Int
    /// Reps over every set.
    public let reps: Int

    /// The volume in `unit`. A session's volume is often above ``Weight/maximum``, so it isn't a
    /// ``Weight``.
    public func volume(in unit: WeightUnit) -> Double {
        Double(volumeInGrams) / unit.gramsPerUnit
    }

    /// Sessions of `exerciseID`, oldest first, from finished workouts that weren't deleted.
    /// Only checked-off, non-warm-up sets count, the same sets records are judged on.
    public static func history(
        of exerciseID: UUID,
        in log: (workouts: [Workout], sets: [WorkoutSet])
    ) -> [Self] {
        let started = Dictionary(
            log.workouts.filter { $0.endedAt != nil && $0.deletedAt == nil }.map { ($0.id, $0.startedAt) }
        ) { first, _ in first }
        let counted = log.sets.filter { set in
            set.exerciseID == exerciseID && set.kind != .warmUp && set.completedAt != nil && set.deletedAt == nil
        }
        return Dictionary(grouping: counted, by: \.workoutID)
            .compactMap { workoutID, sets in started[workoutID].flatMap { Self(date: $0, sets: sets) } }
            .sorted { $0.date < $1.date }
    }

    private init?(date: Date, sets: [WorkoutSet]) {
        guard let topWeight = sets.map(\.weight).max() else { return nil }
        self.date = date
        self.topWeight = topWeight
        estimatedOneRepMax = sets.compactMap(\.estimatedOneRepMax).max()
        volumeInGrams = sets.map(\.volumeInGrams).reduce(0, +)
        reps = sets.map(\.reps).reduce(0, +)
    }
}
