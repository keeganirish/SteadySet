import Foundation

/// Where a circumference is measured.
public enum BodySite: String, CaseIterable, Sendable {
    case neck
    case chest
    case waist
    case hips
    case upperArm
    case thigh
    case calf
}

/// What was measured, in canonical units so a unit toggle can't drift the history.
public enum BodyMeasurement: Hashable, Sendable {
    case bodyWeight(Weight)
    case circumference(BodySite, millimetres: Int)
}

/// A body measurement the person typed into SteadySet.
///
/// Readings from Apple Health are never stored as a `BodyMetric`: they're read live in
/// Data/Health, so nothing that came from Health can reach this model or a sync payload (S-06).
public struct BodyMetric: Identifiable, Hashable, Sendable, Revisioned {
    /// Stable across devices.
    public let id: UUID
    /// The value and what it measures.
    public var measurement: BodyMeasurement
    /// When it was measured, which may be earlier than when it was typed.
    public var measuredAt: Date
    /// Set when the person deletes it.
    public var deletedAt: Date?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates a body metric.
    public init(
        id: UUID,
        measurement: BodyMeasurement,
        measuredAt: Date,
        deletedAt: Date? = nil,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.measurement = measurement
        self.measuredAt = measuredAt
        self.deletedAt = deletedAt
        self.revision = revision
    }
}

extension BodyMetric: Validatable {
    /// Requires a positive, humanly possible circumference; body weight is already range-checked by ``Weight``.
    public func validate() throws(ValidationError) {
        guard case .circumference(_, let millimetres) = measurement else { return }
        try ValidationError.check(Limits.circumferenceMillimetres.contains(millimetres), .circumference)
    }
}
