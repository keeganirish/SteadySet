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
    /// The gym profile applied to new workouts.
    public var activeGymProfileID: UUID?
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
        activeGymProfileID: UUID? = nil,
        training: TrainingProfile? = nil,
        hasFinishedOnboarding: Bool = false,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.weightUnit = weightUnit
        self.activeGymProfileID = activeGymProfileID
        self.training = training
        self.hasFinishedOnboarding = hasFinishedOnboarding
        self.revision = revision
    }
}

extension UserProfile: Validatable {
    /// Requires at least one training day when there are onboarding answers.
    public func validate() throws(ValidationError) {
        try ValidationError.check(training.map { !$0.weekdays.isEmpty } ?? true, .trainingDays)
    }
}
