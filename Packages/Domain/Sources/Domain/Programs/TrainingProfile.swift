import Foundation

/// What the person trains for; sets the reps, sets, rest and exercise choice of a preset plan.
public enum TrainingGoal: String, CaseIterable, Sendable {
    case muscle
    case strength
    case athletic
    case general
}

/// How long the person has trained; new lifters get fewer sets and simpler lifts.
public enum TrainingExperience: String, CaseIterable, Sendable {
    /// Under six months of regular training.
    case new
    case experienced
}

/// The onboarding answers: what a preset plan is built from.
public struct TrainingProfile: Hashable, Sendable {
    /// Sets reps, sets and rest.
    public var goal: TrainingGoal
    /// Sets the number of sets and the squat variation.
    public var experience: TrainingExperience
    /// Training days; the number picks the split.
    public var weekdays: Set<Weekday>

    /// Collects the answers.
    public init(
        goal: TrainingGoal,
        experience: TrainingExperience,
        weekdays: Set<Weekday>
    ) {
        self.goal = goal
        self.experience = experience
        self.weekdays = weekdays
    }
}
