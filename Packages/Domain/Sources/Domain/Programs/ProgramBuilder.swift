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
/// sets and rest by goal and experience, and exercises by equipment. Deterministic apart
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

    /// The plan's workout for one kind of day, not yet on any weekday.
    public static func routine(for day: ProgramDay, _ request: TrainingProfile, makeID: () -> UUID) -> PlannedRoutine {
        PlannedRoutine(day: day, weekdays: [], exercises: exercises(for: day, request, makeID))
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
        if request.tier == .fullGym, let name = gymOverride(for: slot, request) { return name }
        if request.tier != .fullGym, request.hasPullUpBar, let name = barOverride(for: slot, request.tier) {
            return name
        }
        return choices[slot]?.name(for: request.tier)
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

    private static func barOverride(for slot: Slot, _ tier: EquipmentTier) -> String? {
        switch slot {
        case .verticalPull: "Pull-Up"
        case .core where tier == .dumbbells: "Hanging Leg Raise"
        default: nil
        }
    }

    /// The exercise for each slot by tier, by library name. Without a pull-up bar the vertical
    /// pull falls back to the tier's row, which the per-day duplicate check then drops.
    private static let choices: [Slot: Choice] = [
        .squat: Choice("Barbell Back Squat", "Goblet Squat", "Bodyweight Squat"),
        .hinge: Choice("Romanian Deadlift", "Dumbbell Romanian Deadlift", "Glute Bridge"),
        .singleLeg: Choice("Bulgarian Split Squat", "Bulgarian Split Squat", "Bulgarian Split Squat"),
        .horizontalPush: Choice("Barbell Bench Press", "Dumbbell Bench Press", "Push-Up"),
        .verticalPush: Choice("Overhead Press", "Dumbbell Shoulder Press", "Pike Push-Up"),
        .horizontalPull: Choice("Seated Cable Row", "One-Arm Dumbbell Row", "Inverted Row"),
        .verticalPull: Choice("Lat Pulldown", "One-Arm Dumbbell Row", "Inverted Row"),
        .hamstring: Choice("Lying Leg Curl", "Dumbbell Romanian Deadlift", "Glute Bridge"),
        .biceps: Choice("Barbell Curl", "Dumbbell Curl", nil),
        .triceps: Choice("Triceps Pushdown", "Overhead Triceps Extension", "Dip"),
        .calves: Choice("Standing Calf Raise", "Single-Leg Calf Raise", "Single-Leg Calf Raise"),
        .core: Choice("Cable Crunch", "Dead Bug", "Dead Bug"),
        .jump: Choice("Box Jump", "Box Jump", "Box Jump"),
        .broadJump: Choice("Broad Jump", "Broad Jump", "Broad Jump"),
        .swing: Choice("Kettlebell Swing", nil, nil),
    ]

    private struct Choice {
        let fullGym: String
        let dumbbells: String?
        let bodyweight: String?

        init(_ fullGym: String, _ dumbbells: String?, _ bodyweight: String?) {
            self.fullGym = fullGym
            self.dumbbells = dumbbells
            self.bodyweight = bodyweight
        }

        func name(for tier: EquipmentTier) -> String? {
            switch tier {
            case .fullGym: fullGym
            case .dumbbells: dumbbells
            case .bodyweight: bodyweight
            }
        }
    }
}
