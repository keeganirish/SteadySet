import Foundation

/// A saved plan the person starts in one tap.
///
/// Its exercises sync with it as one record: routines are edited rarely and on one device at a
/// time, so per-exercise conflict handling would add schema without saving real edits.
public struct Routine: Identifiable, Hashable, Sendable, Revisioned {
    /// Stable across devices.
    public let id: UUID
    /// Shown on the start screen, widgets and Shortcuts.
    public var name: String
    /// In the order they're performed.
    public var exercises: [RoutineExercise]
    /// Days of the week it's planned for; empty when it isn't on a schedule.
    public var weekdays: Set<Weekday>
    /// The heading the person filed it under; `nil` files it by the muscles it trains.
    public var category: RoutineCategory?
    /// The gym this routine is usually done at, if any.
    public var gymProfileID: UUID?
    /// The routine this one replaces at `gymProfileID`; `nil` for one that isn't a version.
    public var versionOf: UUID?
    /// Set when the person deletes it; past workouts keep a link to it.
    public var deletedAt: Date?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates a routine.
    public init(
        id: UUID,
        name: String,
        exercises: [RoutineExercise],
        weekdays: Set<Weekday> = [],
        category: RoutineCategory? = nil,
        gymProfileID: UUID? = nil,
        versionOf: UUID? = nil,
        deletedAt: Date? = nil,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.name = name
        self.exercises = exercises
        self.weekdays = weekdays
        self.category = category
        self.gymProfileID = gymProfileID
        self.versionOf = versionOf
        self.deletedAt = deletedAt
        self.revision = revision
    }
}

/// One exercise in a routine, with the targets a session is measured against.
public struct RoutineExercise: Identifiable, Hashable, Sendable {
    /// Distinguishes the same exercise appearing twice in one routine.
    public let id: UUID
    /// The ``Exercise`` performed.
    public var exerciseID: UUID
    /// Working sets planned.
    public var targetSets: Int
    /// Reps aimed for in each working set; reaching the top on every set earns more weight.
    public var repRange: ClosedRange<Int>
    /// Planned working weight; `nil` until the person first logs it.
    public var targetWeight: Weight?
    /// When the person last accepted an increase to ``targetWeight``. Sets done before then are
    /// out of date, so the next session is planned at the target instead.
    public var raisedAt: Date?
    /// Overrides the exercise's default rest.
    public var rest: Duration?
    /// How the target weight moves between sessions; `nil` means the person adjusts it by hand.
    public var progression: ProgressionRule?

    /// Creates a routine entry.
    public init(
        id: UUID,
        exerciseID: UUID,
        targetSets: Int,
        repRange: ClosedRange<Int>,
        targetWeight: Weight? = nil,
        raisedAt: Date? = nil,
        rest: Duration? = nil,
        progression: ProgressionRule? = nil
    ) {
        self.id = id
        self.exerciseID = exerciseID
        self.targetSets = targetSets
        self.repRange = repRange
        self.targetWeight = targetWeight
        self.raisedAt = raisedAt
        self.rest = rest
        self.progression = progression
    }
}

extension Routine: Validatable {
    /// Requires a name and valid targets on every exercise.
    public func validate() throws(ValidationError) {
        try ValidationError.checkName(name)
        for exercise in exercises {
            try exercise.validate()
        }
    }
}

extension RoutineExercise {
    /// Rest when neither the routine, the exercise nor the person sets one.
    public static let fallbackRest = Duration.seconds(fallbackRestSeconds)
    /// Working sets a routine can plan, for steppers to match validation.
    public static let targetSetsRange = Limits.targetSets
    /// Reps either end of a rep range can be.
    public static let targetRepsRange = Limits.targetReps
    /// Rest a routine or exercise can set.
    public static let restRange =
        Duration.seconds(Limits.restSeconds.lowerBound)...Duration.seconds(Limits.restSeconds.upperBound)
    /// How far one tap moves a rest, in the editor and on the running timer.
    public static let restAdjustment = Duration.seconds(restAdjustmentSeconds)

    private static let fallbackRestSeconds: Int64 = 90
    private static let restAdjustmentSeconds: Int64 = 15

    /// The rest after a set: this entry's override, else the exercise's default, else the
    /// person's default `fallback`.
    public func rest(for exercise: Exercise?, default fallback: Duration) -> Duration {
        rest ?? exercise?.defaultRest ?? fallback
    }
}

extension RoutineExercise: Validatable {
    /// Requires realistic set and rep targets, rest and progression rule.
    public func validate() throws(ValidationError) {
        try ValidationError.check(Limits.targetSets.contains(targetSets), .targetSets)
        try ValidationError.check(
            Limits.targetReps.contains(repRange.lowerBound) && Limits.targetReps.contains(repRange.upperBound),
            .targetReps
        )
        try ValidationError.checkRest(rest)
        try progression?.validate()
    }
}
