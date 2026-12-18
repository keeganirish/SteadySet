import Foundation

/// The person's training preferences. There is one per person.
///
/// Identity (email, Apple ID) belongs to the auth provider and is deliberately not here:
/// the less this model holds, the less a sync bug or breach could expose.
public struct UserProfile: Identifiable, Hashable, Sendable, Revisioned {
    /// The weekly target until the person picks one: low enough that a new streak is easy to
    /// start, and changeable from the dashboard.
    public static let defaultWeeklyTarget = 3
    /// Weekly targets a person can pick; the streak counts days, so seven at most.
    public static let weeklyTargetRange = Limits.weeklyTarget

    /// Stable across devices; matches the account ID once the person signs in.
    public let id: UUID
    /// Unit for display and input, unless an exercise overrides it.
    public var weightUnit: WeightUnit
    /// Workouts per week the streak measures against.
    public var weeklyTarget: Int
    /// The gym profile applied to new workouts.
    public var activeGymProfileID: UUID?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates a profile.
    public init(
        id: UUID,
        weightUnit: WeightUnit,
        weeklyTarget: Int,
        activeGymProfileID: UUID? = nil,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.weightUnit = weightUnit
        self.weeklyTarget = weeklyTarget
        self.activeGymProfileID = activeGymProfileID
        self.revision = revision
    }
}

extension UserProfile: Validatable {
    /// Requires a weekly target of one to seven workouts, since the streak counts days.
    public func validate() throws(ValidationError) {
        try ValidationError.check(Self.weeklyTargetRange.contains(weeklyTarget), .weeklyTarget)
    }
}
