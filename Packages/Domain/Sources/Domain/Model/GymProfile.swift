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

extension GymProfile {
    /// Identifies the default place in every install, like a built-in exercise, so restoring a
    /// backup or syncing can't leave the person with two of them.
    public static let defaultID = UUID(
        uuid: (
            UInt8(ascii: "S"), UInt8(ascii: "S"), UInt8(ascii: "P"), UInt8(ascii: "L"),
            0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
        )
    )

    /// Whether this is where the person trains unless a day says otherwise. It can't be deleted.
    public var isDefault: Bool { id == Self.defaultID }

    /// The default place as the setup answers describe it, or with everything if setup was
    /// skipped, until the person changes it.
    public static func standard(named name: String, for training: TrainingProfile?, revision: HybridTimestamp) -> Self {
        Self(
            id: defaultID,
            name: name,
            equipment: training?.equipment ?? Set(Equipment.allCases),
            revision: revision
        )
    }
}
