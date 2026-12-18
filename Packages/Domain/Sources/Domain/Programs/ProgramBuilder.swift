import Foundation

/// One routine of a preset plan, before it is named and saved.
public struct PlannedRoutine: Sendable {
    /// Which day of the split it is; the app turns this into a localized name.
    public let day: ProgramDay
    /// The weekdays it's done on.
    public let weekdays: Set<Weekday>
    /// Exercises in order, with sets, reps and rest from the goal.
    public let exercises: [RoutineExercise]
}

/// Builds a weekly plan from onboarding answers: a split template by number of days, reps,
/// sets and rest by goal and experience, and exercises for a full gym. Deterministic apart
/// from the IDs it's given, so every combination can be tested.
public enum ProgramBuilder {
    /// The plan for `request`, one routine per split day, weekdays assigned in calendar order.
    /// Seven days repeat the six-day split's first day.
    public static func plan(for request: TrainingProfile, makeID: () -> UUID) -> [PlannedRoutine] {
        let weekdays = request.weekdays.sorted { $0.rawValue < $1.rawValue }
        let split = ProgramDay.split(days: weekdays.count)
        return split.enumerated().map { index, day in
            let days = weekdays.enumerated().filter { $0.offset % split.count == index }.map(\.element)
            return PlannedRoutine(day: day, weekdays: Set(days), exercises: exercises(for: day, request, makeID))
        }
    }

    private static func exercises(
        for day: ProgramDay,
        _ request: TrainingProfile,
        _ makeID: () -> UUID
    ) -> [RoutineExercise] {
        var slots = day.slots
        if request.goal == .athletic, day.isLowerDay {
            slots = [(.jump, .power), (.broadJump, .power)] + slots
            slots.append((.swing, .accessory))
        }
        if request.goal == .general {
            slots = Array(slots.prefix(TrainingGoal.generalExerciseLimit))
        }
        var used: Set<UUID> = []
        return slots.compactMap { slot, role in
            // A tier can map two slots to one exercise; doing it twice in a day adds nothing.
            guard let exerciseID = exercise(for: slot, request), used.insert(exerciseID).inserted else { return nil }
            let dose = request.goal.dose(for: role)
            return RoutineExercise(
                id: makeID(),
                exerciseID: exerciseID,
                targetSets: dose.sets(for: request.experience),
                repRange: dose.reps,
                rest: .seconds(dose.restSeconds)
            )
        }
    }

    static func exercise(for slot: Slot, _ request: TrainingProfile) -> UUID? {
        exerciseName(for: slot, request).flatMap(ExerciseLibrary.id(named:))
    }

    private static func exerciseName(for slot: Slot, _ request: TrainingProfile) -> String? {
        gymOverride(for: slot, request) ?? gymChoices[slot]
    }

    /// Heavier barbell lifts for strength and athletic goals; a machine squat for new lifters.
    private static func gymOverride(for slot: Slot, _ request: TrainingProfile) -> String? {
        let heavy = request.goal == .strength || request.goal == .athletic
        return switch slot {
        case .squat where request.experience == .new && !heavy: "Leg Press"
        case .hinge where request.goal == .strength: "Deadlift"
        case .horizontalPull where heavy: "Barbell Row"
        default: nil
        }
    }

    /// The full-gym exercise for each slot, by library name.
    private static let gymChoices: [Slot: String] = [
        .squat: "Barbell Back Squat",
        .hinge: "Romanian Deadlift",
        .singleLeg: "Bulgarian Split Squat",
        .horizontalPush: "Barbell Bench Press",
        .verticalPush: "Overhead Press",
        .horizontalPull: "Seated Cable Row",
        .verticalPull: "Lat Pulldown",
        .hamstring: "Lying Leg Curl",
        .biceps: "Barbell Curl",
        .triceps: "Triceps Pushdown",
        .calves: "Standing Calf Raise",
        .core: "Cable Crunch",
        .jump: "Box Jump",
        .broadJump: "Broad Jump",
        .swing: "Kettlebell Swing",
    ]
}
