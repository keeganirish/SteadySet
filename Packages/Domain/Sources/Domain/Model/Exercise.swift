import Foundation

/// A movement the person logs sets of, either from the built-in library or their own.
public struct Exercise: Identifiable, Hashable, Sendable, Revisioned {
    /// Stable across devices; generated on the device that created the exercise.
    public let id: UUID
    /// The name shown everywhere; built-in names are localised at display time.
    public var name: String
    /// Main muscle group trained.
    public var muscleGroup: MuscleGroup
    /// Equipment needed to perform it.
    public var equipment: Equipment
    /// Overrides the person's unit, for example a machine whose stack is labelled in kilograms.
    public var weightUnit: WeightUnit?
    /// Rest timer length after a set, when the routine doesn't set its own.
    public var defaultRest: Duration?
    /// Set when the person deletes it; the exercise stays so past workouts keep their history.
    public var deletedAt: Date?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates an exercise.
    public init(
        id: UUID,
        name: String,
        muscleGroup: MuscleGroup,
        equipment: Equipment,
        weightUnit: WeightUnit? = nil,
        defaultRest: Duration? = nil,
        deletedAt: Date? = nil,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.name = name
        self.muscleGroup = muscleGroup
        self.equipment = equipment
        self.weightUnit = weightUnit
        self.defaultRest = defaultRest
        self.deletedAt = deletedAt
        self.revision = revision
    }
}

extension Exercise: Validatable {
    /// Requires a name and a rest of at most an hour.
    public func validate() throws(ValidationError) {
        try ValidationError.checkName(name)
        try ValidationError.checkRest(defaultRest)
    }
}
