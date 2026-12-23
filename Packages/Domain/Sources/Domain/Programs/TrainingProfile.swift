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

/// The equipment a preset plan may use.
public enum EquipmentTier: String, CaseIterable, Sendable {
    case fullGym
    case dumbbells
    case bodyweight

    /// The equipment a gym profile for this tier lists.
    public var equipment: Set<Equipment> {
        switch self {
        case .fullGym: Set(Equipment.allCases)
        case .dumbbells: [.dumbbell, .bench, .bodyweight]
        case .bodyweight: [.bodyweight]
        }
    }
}

/// The onboarding answers: what a preset plan is built from.
public struct TrainingProfile: Hashable, Sendable {
    /// Sets reps, sets and rest.
    public var goal: TrainingGoal
    /// Sets the number of sets and the squat variation.
    public var experience: TrainingExperience
    /// Training days; the number picks the split.
    public var weekdays: Set<Weekday>
    /// Picks the exercise for each movement.
    public var tier: EquipmentTier
    /// Allows pull-ups and hanging leg raises outside a full gym.
    public var hasPullUpBar: Bool

    /// Collects the answers.
    public init(
        goal: TrainingGoal,
        experience: TrainingExperience,
        weekdays: Set<Weekday>,
        tier: EquipmentTier,
        hasPullUpBar: Bool
    ) {
        self.goal = goal
        self.experience = experience
        self.weekdays = weekdays
        self.tier = tier
        self.hasPullUpBar = hasPullUpBar
    }
}

extension TrainingProfile {
    /// Everything the person said they have.
    public var equipment: Set<Equipment> {
        hasPullUpBar ? tier.equipment.union([.pullUpBar]) : tier.equipment
    }
}
