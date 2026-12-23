import Foundation

/// Routines sent from one person to another, holding only what the receiver needs to do them.
///
/// Weights, places, history, notes, record IDs and the sender's identity have no field here, so
/// a link can't carry them.
public struct SharedWorkouts: Hashable, Sendable {
    /// In the order the sender listed them.
    public let routines: [SharedRoutine]

    /// Wraps `routines` for a link.
    public init(routines: [SharedRoutine]) {
        self.routines = routines
    }
}

/// One day's workout as the sender planned it.
public struct SharedRoutine: Hashable, Sendable {
    /// The routine's name, without invisible characters.
    public let name: String
    /// The days the sender does it on; empty for a saved routine.
    public let weekdays: Set<Weekday>
    /// In the order they're performed.
    public let exercises: [SharedExercise]

    /// Creates a shared routine.
    public init(name: String, weekdays: Set<Weekday>, exercises: [SharedExercise]) {
        self.name = name.withoutInvisibleCharacters
        self.weekdays = weekdays
        self.exercises = exercises
    }
}

/// One exercise of a shared routine, with its targets.
public struct SharedExercise: Hashable, Sendable {
    /// What is performed.
    public let movement: SharedMovement
    /// Working sets planned.
    public let targetSets: Int
    /// Reps aimed for in each working set.
    public let repRange: ClosedRange<Int>
    /// Rest after each set; `nil` when the sender relies on their app-wide default.
    public let rest: Duration?

    /// Creates a shared exercise.
    public init(movement: SharedMovement, targetSets: Int, repRange: ClosedRange<Int>, rest: Duration?) {
        self.movement = movement
        self.targetSets = targetSets
        self.repRange = repRange
        self.rest = rest
    }
}

/// How a link names an exercise.
public enum SharedMovement: Hashable, Sendable {
    /// An ``ExerciseLibrary`` exercise, which has the same ID on every phone.
    case builtIn(UUID)
    /// The sender's own exercise, described in full because the receiver may not have it.
    case custom(CustomMovement)
}

/// The sender's own exercise.
public struct CustomMovement: Hashable, Sendable {
    /// The name the sender typed, without invisible characters.
    public let name: String
    /// Main muscle group trained.
    public let muscleGroup: MuscleGroup
    /// Equipment needed.
    public let equipment: Equipment

    /// Describes an exercise the person added.
    public init(name: String, muscleGroup: MuscleGroup, equipment: Equipment) {
        self.name = name.withoutInvisibleCharacters
        self.muscleGroup = muscleGroup
        self.equipment = equipment
    }
}

extension SharedWorkouts: Validatable {
    /// Requires what the app requires of typed routines, and at most one routine a day.
    public func validate() throws(ValidationError) {
        for routine in routines {
            try routine.validate()
        }
        let days = routines.flatMap(\.weekdays)
        try ValidationError.check(Set(days).count == days.count, .weekdays)
    }
}

extension SharedRoutine: Validatable {
    /// Requires a name and valid targets on every exercise.
    public func validate() throws(ValidationError) {
        try ValidationError.checkName(name)
        for exercise in exercises {
            try exercise.validate()
        }
    }
}

extension SharedExercise: Validatable {
    /// Requires the same targets as ``RoutineExercise``, and a name on a custom exercise.
    public func validate() throws(ValidationError) {
        if case .custom(let custom) = movement { try ValidationError.checkName(custom.name) }
        try ValidationError.checkTargets(sets: targetSets, repRange: repRange, rest: rest)
    }
}

extension String {
    /// This text without control characters, line breaks or direction overrides, which could make
    /// a name from a link display as something else.
    var withoutInvisibleCharacters: String {
        let visible = unicodeScalars.filter { scalar in
            switch scalar.properties.generalCategory {
            case .control, .lineSeparator, .paragraphSeparator: false
            default: !scalar.properties.isBidiControl
            }
        }
        return Self(UnicodeScalarView(visible)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
