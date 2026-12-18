/// Sets, reps and rest for one exercise of a preset plan.
struct Dose {
    /// From a new lifter's count to an experienced lifter's.
    let sets: ClosedRange<Int>
    let reps: ClosedRange<Int>
    let restSeconds: Int64

    func sets(for experience: TrainingExperience) -> Int {
        experience == .new ? sets.lowerBound : sets.upperBound
    }
}

/// The plan's evidence table: heavier, lower-rep main lifts for strength and power, moderate
/// reps for muscle, fewer sets for general fitness, and fewer sets for new lifters while
/// technique settles.
extension TrainingGoal {
    /// General fitness keeps sessions short.
    static let generalExerciseLimit = 5

    private enum Sets {
        static let fixed = 3...3
        static let standard = 3...4
        static let heavy = 3...5
        static let short = 2...3
    }

    private enum Reps {
        static let power = 3...5
        static let heavy = 3...6
        static let moderate = 6...10
        static let medium = 8...12
        static let light = 10...15
    }

    private enum Rest {
        static let brief: Int64 = 75
        static let short: Int64 = 90
        static let medium: Int64 = 120
        static let long: Int64 = 150
        static let full: Int64 = 180
    }

    func dose(for role: SlotRole) -> Dose {
        switch role {
        case .power: Dose(sets: Sets.fixed, reps: Reps.power, restSeconds: Rest.full)
        case .main: mainDose
        case .accessory: accessoryDose
        }
    }

    private var mainDose: Dose {
        switch self {
        case .muscle: Dose(sets: Sets.standard, reps: Reps.moderate, restSeconds: Rest.long)
        case .strength: Dose(sets: Sets.heavy, reps: Reps.heavy, restSeconds: Rest.full)
        case .athletic: Dose(sets: Sets.standard, reps: Reps.heavy, restSeconds: Rest.full)
        case .general: Dose(sets: Sets.short, reps: Reps.medium, restSeconds: Rest.medium)
        }
    }

    private var accessoryDose: Dose {
        switch self {
        case .muscle: Dose(sets: Sets.fixed, reps: Reps.light, restSeconds: Rest.short)
        case .strength: Dose(sets: Sets.fixed, reps: Reps.medium, restSeconds: Rest.medium)
        case .athletic: Dose(sets: Sets.standard, reps: Reps.medium, restSeconds: Rest.short)
        case .general: Dose(sets: Sets.short, reps: Reps.light, restSeconds: Rest.brief)
        }
    }
}
