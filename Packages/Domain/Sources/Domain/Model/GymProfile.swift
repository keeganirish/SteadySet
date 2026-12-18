import Foundation

/// A place the person trains, such as home or a hotel gym, and the equipment it has.
public struct GymProfile: Identifiable, Hashable, Sendable, Revisioned {
    /// Stable across devices.
    public let id: UUID
    /// The person's name for it.
    public var name: String
    /// Equipment available there; exercise suggestions are limited to it.
    public var equipment: Set<Equipment>
    /// Set when the person deletes it.
    public var deletedAt: Date?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates a gym profile.
    public init(id: UUID, name: String, equipment: Set<Equipment>, deletedAt: Date? = nil, revision: HybridTimestamp) {
        self.id = id
        self.name = name
        self.equipment = equipment
        self.deletedAt = deletedAt
        self.revision = revision
    }
}

extension GymProfile: Validatable {
    /// Requires a name.
    public func validate() throws(ValidationError) {
        try ValidationError.checkName(name)
    }
}
