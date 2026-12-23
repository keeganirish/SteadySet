/// How a workout's sets divide between the areas of the body, for comparing what two workouts train.
///
/// Core, calves, forearms and full-body moves are left out: they vary between routines that are
/// otherwise the same kind of day, so counting them would hide a good match.
struct MuscleShares {
    /// The legs are one area because leg days split their sets between front and back so differently
    /// that comparing the two would reject ordinary leg days.
    private enum Area: CaseIterable {
        case chest, back, shoulders, biceps, triceps, legs

        init?(_ muscle: MuscleGroup) {
            switch muscle {
            case .chest: self = .chest
            case .back: self = .back
            case .shoulders: self = .shoulders
            case .biceps: self = .biceps
            case .triceps: self = .triceps
            case .quadriceps, .hamstrings, .glutes: self = .legs
            case .forearms, .core, .calves, .fullBody: return nil
            }
        }
    }

    /// A main lift counts as this many accessories, since presets give it more and heavier sets.
    private static let mainLiftWeight = 2

    /// The muscles with at least one set. Glutes count as hamstrings, because the same hip lifts
    /// train both.
    let trained: Set<MuscleGroup>
    /// Each area's part of the total; the parts add up to 1.
    private let shares: [Area: Double]

    private init(weights: [(muscle: MuscleGroup, weight: Int)]) {
        var totals: [Area: Int] = [:]
        var trained: Set<MuscleGroup> = []
        for (muscle, weight) in weights {
            guard let area = Area(muscle) else { continue }
            totals[area, default: 0] += weight
            trained.insert(muscle == .glutes ? .hamstrings : muscle)
        }
        let sum = totals.values.reduce(0, +)
        shares = totals.mapValues { Double($0) / Double(sum) }
        self.trained = trained
    }

    /// The shares of a saved routine's planned sets. Exercises missing from `catalog` are skipped.
    init(_ exercises: [RoutineExercise], in catalog: ExerciseCatalog) {
        self.init(
            weights: exercises.compactMap { planned in
                catalog[planned.exerciseID].map { ($0.muscleGroup, planned.targetSets) }
            }
        )
    }

    /// The shares a template day calls for.
    init(_ day: ProgramDay) {
        self.init(weights: day.slots.map { ($0.slot.muscle, $0.role == .main ? Self.mainLiftWeight : 1) })
    }

    /// The part of the work two workouts have in common, from 0 to 1.
    func overlap(with other: Self) -> Double {
        // In a fixed order: adding in dictionary order could round differently on each launch.
        Area.allCases.reduce(0) { total, area in
            total + min(shares[area, default: 0], other.shares[area, default: 0])
        }
    }
}
