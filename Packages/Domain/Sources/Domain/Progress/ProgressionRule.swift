/// The person's own rule for moving a lift's working weight, such as
/// "hit every rep twice in a row: add 5 lb; miss twice: drop 10%".
public struct ProgressionRule: Hashable, Sendable {
    /// Consecutive successful sessions before the weight goes up.
    public var increaseAfter: Int
    /// How much to add, and the step deloads round to, such as the smallest plate pair.
    public var increment: Weight
    /// Consecutive missed sessions before the weight comes down.
    public var deloadAfter: Int
    /// How far a deload drops the weight, in percent.
    public var deloadPercent: Int

    /// Creates a rule.
    public init(increaseAfter: Int, increment: Weight, deloadAfter: Int, deloadPercent: Int) {
        self.increaseAfter = increaseAfter
        self.increment = increment
        self.deloadAfter = deloadAfter
        self.deloadPercent = deloadPercent
    }
}

/// What the next session's working weight should be.
public enum ProgressionSuggestion: Equatable, Sendable {
    case increase(to: Weight)
    case hold(at: Weight)
    case deload(to: Weight)
}

extension ProgressionRule {
    private static let percent = 100

    /// Suggests next session's weight from past sessions of this exercise, newest first.
    ///
    /// Only sessions at or above the current target count, so the sessions that earned the last
    /// increase can't earn another. A session succeeds when it has at least the target number of
    /// working sets and every one reaches the top of the rep range, and misses when any set falls
    /// below the bottom; anything between is progress at this weight. Sessions with no checked-off
    /// working sets, such as a skipped exercise, are ignored rather than counted as misses.
    public func suggestion(for target: RoutineExercise, sessions: [[WorkoutSet]]) -> ProgressionSuggestion? {
        guard let weight = target.targetWeight else { return nil }
        let outcomes = sessions.lazy
            .map { $0.filter { $0.kind == .working && $0.completedAt != nil && $0.deletedAt == nil } }
            .filter { !$0.isEmpty }
            .prefix { $0.allSatisfy { $0.weight >= weight } }
            .map { Outcome(of: $0, against: target) }
        guard let latest = outcomes.first else { return .hold(at: weight) }
        let run = outcomes.prefix { $0 == latest }.count

        if latest == .topOfRange, run >= increaseAfter, let raised = Weight(grams: weight.grams + increment.grams) {
            return .increase(to: raised)
        }
        if latest == .belowRange, run >= deloadAfter {
            return .deload(to: deloaded(weight))
        }
        return .hold(at: weight)
    }

    private enum Outcome {
        case topOfRange, withinRange, belowRange

        init(of working: [WorkoutSet], against target: RoutineExercise) {
            if working.contains(where: { $0.reps < target.repRange.lowerBound }) {
                self = .belowRange
            } else if working.count >= target.targetSets,
                working.allSatisfy({ $0.reps >= target.repRange.upperBound })
            {
                self = .topOfRange
            } else {
                self = .withinRange
            }
        }
    }

    /// Drops by `deloadPercent`, then rounds to the nearest `increment` so the bar is loadable.
    private func deloaded(_ weight: Weight) -> Weight {
        let reduced = weight.grams * (Self.percent - deloadPercent) / Self.percent
        guard increment.grams > 0 else { return Weight(grams: reduced) ?? weight }
        let steps = (Double(reduced) / Double(increment.grams)).rounded()
        return Weight(grams: Int(steps) * increment.grams) ?? weight
    }
}

extension ProgressionRule: Validatable {
    /// Requires a positive increment, thresholds of one to ten sessions and a deload under half.
    public func validate() throws(ValidationError) {
        try ValidationError.check(increment.grams > 0, .increment)
        try ValidationError.check(Limits.progressionSessions.contains(increaseAfter), .increaseAfter)
        try ValidationError.check(Limits.progressionSessions.contains(deloadAfter), .deloadAfter)
        try ValidationError.check(Limits.deloadPercent.contains(deloadPercent), .deloadPercent)
    }
}
