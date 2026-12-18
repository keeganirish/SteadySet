import Foundation

/// How a set counts towards progress. Warm-ups never set records; overload rules read only working sets.
public enum SetKind: String, CaseIterable, Sendable {
    case warmUp
    case working
    case drop
    case failure
}

/// One logged set: the unit of sync and conflict resolution.
public struct WorkoutSet: Identifiable, Hashable, Sendable, Revisioned {
    /// Stable across devices; also the sync upsert key, so a retried push can't duplicate a set.
    public let id: UUID
    /// The ``Workout`` it belongs to.
    public var workoutID: UUID
    /// The ``Exercise`` performed.
    public var exerciseID: UUID
    /// Order within the workout.
    public var position: Int
    /// How the set counts.
    public var kind: SetKind
    /// Repetitions completed.
    public var reps: Int
    /// Load lifted; zero grams for an unweighted bodyweight set.
    public var weight: Weight
    /// Rate of perceived exertion, 1–10. Reps in reserve is 10 − RPE, so one field covers both.
    public var rpe: Double?
    /// The person's own note on the set.
    public var note: String?
    /// When it was checked off; `nil` while it's only planned.
    public var completedAt: Date?
    /// Set when the person deletes it.
    public var deletedAt: Date?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates a set.
    public init(
        id: UUID,
        workoutID: UUID,
        exerciseID: UUID,
        position: Int,
        kind: SetKind = .working,
        reps: Int,
        weight: Weight,
        rpe: Double? = nil,
        note: String? = nil,
        completedAt: Date? = nil,
        deletedAt: Date? = nil,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.workoutID = workoutID
        self.exerciseID = exerciseID
        self.position = position
        self.kind = kind
        self.reps = reps
        self.weight = weight
        self.rpe = rpe
        self.note = note
        self.completedAt = completedAt
        self.deletedAt = deletedAt
        self.revision = revision
    }
}

extension WorkoutSet: Validatable {
    /// Allows zero reps, which records a failed attempt; rejects impossible counts and RPE.
    public func validate() throws(ValidationError) {
        try ValidationError.check(Limits.reps.contains(reps), .reps)
        try ValidationError.check(position >= 0, .position)
        try ValidationError.check(rpe.map(Limits.rpe.contains) ?? true, .rpe)
        try ValidationError.checkNote(note)
    }
}
