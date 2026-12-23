import Foundation

/// The person's training preferences. There is one per person.
///
/// Identity (email, Apple ID) belongs to the auth provider and is deliberately not here:
/// the less this model holds, the less a sync bug or breach could expose.
public struct UserProfile: Identifiable, Hashable, Sendable, Revisioned {
    /// Stable across devices; matches the account ID once the person signs in.
    public let id: UUID
    /// Unit for display and input, unless an exercise overrides it.
    public var weightUnit: WeightUnit
    /// Rest between sets when neither the routine nor the exercise sets one; `nil` for the app's.
    public var defaultRest: Duration?
    /// The onboarding answers; nil if the person skipped onboarding.
    public var training: TrainingProfile?
    /// Whether onboarding has run, finished or skipped, so it shows only on first launch.
    public var hasFinishedOnboarding: Bool
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates a profile.
    public init(
        id: UUID,
        weightUnit: WeightUnit,
        defaultRest: Duration? = nil,
        training: TrainingProfile? = nil,
        hasFinishedOnboarding: Bool = false,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.weightUnit = weightUnit
        self.defaultRest = defaultRest
        self.training = training
        self.hasFinishedOnboarding = hasFinishedOnboarding
        self.revision = revision
    }
}

extension UserProfile: Validatable {
    /// Requires at least one training day when there are onboarding answers, and a rest time in range.
    public func validate() throws(ValidationError) {
        try ValidationError.checkRest(defaultRest)
        try ValidationError.check(training.map { !$0.weekdays.isEmpty } ?? true, .trainingDays)
    }
}

extension UserProfile {
    /// The unit and rest features fall back on, and the equipment the person has.
    public var preferences: Preferences {
        Preferences(
            unit: weightUnit,
            rest: defaultRest ?? RoutineExercise.fallbackRest,
            equipment: training?.equipment
        )
    }
}

/// The person's defaults, used wherever an exercise or routine doesn't set its own.
public struct Preferences: Equatable, Sendable {
    /// Pounds and the app's rest, until the person chooses.
    public static let standard = Self(unit: .pounds, rest: RoutineExercise.fallbackRest)

    /// Unit for display and input.
    public var unit: WeightUnit
    /// Rest between sets.
    public var rest: Duration
    /// What the person can train with; `nil` until they answer that question in setup.
    public var equipment: Set<Equipment>?

    /// Defaults of `unit` and `rest`, with the person's `equipment` if known.
    public init(unit: WeightUnit, rest: Duration, equipment: Set<Equipment>? = nil) {
        self.unit = unit
        self.rest = rest
        self.equipment = equipment
    }
}
