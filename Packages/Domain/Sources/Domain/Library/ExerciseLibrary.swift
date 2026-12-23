import Foundation

/// The exercises every install starts with, so a first workout needs no setup.
///
/// Built-ins aren't stored until the person changes one: the store's copy then wins by
/// revision, because every built-in carries the earliest possible revision.
public enum ExerciseLibrary {
    /// Every built-in exercise, in the order the picker lists them.
    public static let exercises: [Exercise] = entries.enumerated().map { index, entry in
        Exercise(
            id: id(at: index),
            name: entry.name,
            muscleGroup: entry.muscleGroup,
            equipment: entry.equipment,
            defaultRest: .seconds(entry.rest.rawValue),
            revision: HybridTimestamp(milliseconds: 0, counter: 0, node: namespace)
        )
    }

    /// The built-in with this exact name; for presets, which name exercises in code.
    static func id(named name: String) -> UUID? {
        entries.firstIndex { $0.name == name }.map(id(at:))
    }

    /// Where the built-in with `id` sits in the library, which never changes.
    static func position(of id: UUID) -> Int? {
        exercises.firstIndex { $0.id == id }
    }

    /// The built-in at `position`, if this version of the app has it.
    static func id(atPosition position: Int) -> UUID? {
        entries.indices.contains(position) ? id(at: position) : nil
    }

    /// Whether `id` names a built-in, whose name and tags the person can't change.
    public static func contains(_ id: UUID) -> Bool {
        exercises.contains { $0.id == id }
    }

    /// Whether `id` names a built-in single-joint lift, such as a curl, which moves up in
    /// smaller steps than a compound lift. The person's own exercises count as compound.
    public static func isIsolation(_ id: UUID) -> Bool {
        guard let index = position(of: id) else { return false }
        return entries[index].rest == .short
    }

    /// Built-ins with the person's changes applied, followed by their own exercises by name.
    public static func merged(with stored: [Exercise]) -> [Exercise] {
        let storedByID = Dictionary(stored.map { ($0.id, $0) }) { first, _ in first }
        let builtIns = exercises.map { storedByID[$0.id] ?? $0 }
        let custom =
            stored
            .filter { !contains($0.id) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return builtIns + custom
    }

    /// Built-in IDs are this prefix followed by the entry's index, so they're identical on
    /// every device and survive reinstalls. `entries` is append-only for the same reason.
    private static let namespace: UUID = {
        var bytes: uuid_t = (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
        (bytes.0, bytes.1, bytes.2, bytes.3) = (
            UInt8(ascii: "S"), UInt8(ascii: "S"), UInt8(ascii: "E"), UInt8(ascii: "X")
        )
        return UUID(uuid: bytes)
    }()

    private static func id(at index: Int) -> UUID {
        var bytes = namespace.uuid
        bytes.15 = UInt8(truncatingIfNeeded: index)
        bytes.14 = UInt8(truncatingIfNeeded: index >> UInt8.bitWidth)
        return UUID(uuid: bytes)
    }

    /// Seconds between sets: longer for heavy compound lifts, short for isolation work.
    private enum Rest: Int64 {
        case heavy = 180
        case standard = 120
        case short = 90
    }

    private struct Entry {
        let name: String
        let muscleGroup: MuscleGroup
        let equipment: Equipment
        let rest: Rest

        init(_ name: String, _ muscleGroup: MuscleGroup, _ equipment: Equipment, _ rest: Rest) {
            self.name = name
            self.muscleGroup = muscleGroup
            self.equipment = equipment
            self.rest = rest
        }
    }

    private static let entries = [
        Entry("Barbell Bench Press", .chest, .barbell, .heavy),
        Entry("Incline Dumbbell Press", .chest, .dumbbell, .standard),
        Entry("Dumbbell Fly", .chest, .dumbbell, .short),
        Entry("Cable Crossover", .chest, .cable, .short),
        Entry("Push-Up", .chest, .bodyweight, .short),
        Entry("Barbell Back Squat", .quadriceps, .barbell, .heavy),
        Entry("Front Squat", .quadriceps, .barbell, .heavy),
        Entry("Leg Press", .quadriceps, .machine, .standard),
        Entry("Leg Extension", .quadriceps, .machine, .short),
        Entry("Bulgarian Split Squat", .quadriceps, .bodyweight, .standard),
        Entry("Deadlift", .back, .barbell, .heavy),
        Entry("Romanian Deadlift", .hamstrings, .barbell, .standard),
        Entry("Lying Leg Curl", .hamstrings, .machine, .short),
        Entry("Hip Thrust", .glutes, .barbell, .standard),
        Entry("Standing Calf Raise", .calves, .machine, .short),
        Entry("Overhead Press", .shoulders, .barbell, .heavy),
        Entry("Dumbbell Shoulder Press", .shoulders, .dumbbell, .standard),
        Entry("Lateral Raise", .shoulders, .dumbbell, .short),
        Entry("Face Pull", .shoulders, .cable, .short),
        Entry("Pull-Up", .back, .pullUpBar, .standard),
        Entry("Lat Pulldown", .back, .cable, .standard),
        Entry("Barbell Row", .back, .barbell, .standard),
        Entry("Seated Cable Row", .back, .cable, .standard),
        Entry("One-Arm Dumbbell Row", .back, .dumbbell, .standard),
        Entry("Barbell Curl", .biceps, .barbell, .short),
        Entry("Dumbbell Curl", .biceps, .dumbbell, .short),
        Entry("Hammer Curl", .biceps, .dumbbell, .short),
        Entry("Triceps Pushdown", .triceps, .cable, .short),
        Entry("Overhead Triceps Extension", .triceps, .dumbbell, .short),
        Entry("Dip", .triceps, .bodyweight, .standard),
        Entry("Hanging Leg Raise", .core, .pullUpBar, .short),
        Entry("Cable Crunch", .core, .cable, .short),
        Entry("Wrist Curl", .forearms, .dumbbell, .short),
        Entry("Kettlebell Swing", .fullBody, .kettlebell, .standard),
        Entry("Goblet Squat", .quadriceps, .dumbbell, .standard),
        Entry("Bodyweight Squat", .quadriceps, .bodyweight, .short),
        Entry("Dumbbell Romanian Deadlift", .hamstrings, .dumbbell, .standard),
        Entry("Glute Bridge", .glutes, .bodyweight, .short),
        Entry("Dumbbell Bench Press", .chest, .dumbbell, .standard),
        Entry("Pike Push-Up", .shoulders, .bodyweight, .standard),
        Entry("Inverted Row", .back, .bodyweight, .standard),
        Entry("Single-Leg Calf Raise", .calves, .bodyweight, .short),
        Entry("Dead Bug", .core, .bodyweight, .short),
        Entry("Box Jump", .fullBody, .bodyweight, .heavy),
        Entry("Broad Jump", .fullBody, .bodyweight, .heavy),
    ]
}
