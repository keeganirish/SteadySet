import Foundation

/// A body weight the person typed into SteadySet.
///
/// Readings from Apple Health are never stored as a `BodyMetric`: they're read live in
/// Data/Health, so nothing that came from Health can reach this model or a sync payload (S-06).
public struct BodyMetric: Identifiable, Hashable, Sendable, Revisioned {
    /// Stable across devices.
    public let id: UUID
    /// What the person weighed.
    public var weight: Weight
    /// When it was measured, which may be earlier than when it was typed.
    public var measuredAt: Date
    /// Set when the person deletes it.
    public var deletedAt: Date?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates a body metric.
    public init(
        id: UUID,
        weight: Weight,
        measuredAt: Date,
        deletedAt: Date? = nil,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.weight = weight
        self.measuredAt = measuredAt
        self.deletedAt = deletedAt
        self.revision = revision
    }
}

extension BodyMetric: Validatable {
    /// Never throws: ``Weight`` is already range-checked.
    public func validate() throws(ValidationError) {}
}
