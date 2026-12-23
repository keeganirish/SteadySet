import Foundation

extension Routine {
    /// The heading this routine is listed under: the person's choice, else the part of the body
    /// that most of its sets train.
    public func resolvedCategory(in catalog: ExerciseCatalog) -> RoutineCategory {
        category ?? automaticCategory(in: catalog)
    }

    /// The heading for the muscles this routine trains, ignoring the person's choice.
    func automaticCategory(in catalog: ExerciseCatalog) -> RoutineCategory {
        var sets: [BodyRegion: Int] = [:]
        for entry in exercises {
            guard let muscles = catalog[entry.exerciseID]?.muscleGroup, let region = BodyRegion(muscles) else {
                continue
            }
            sets[region, default: 0] += entry.targetSets
        }
        let (push, pull, legs) = (sets[.push, default: 0], sets[.pull, default: 0], sets[.legs, default: 0])
        let upper = push + pull
        guard upper + legs > 0 else { return sets[.whole] == nil ? .other : .fullBody }
        if isShare(legs, of: upper + legs, atLeast: Self.lowerPercent) { return .lowerBody }
        guard isShare(upper, of: upper + legs, atLeast: Self.upperPercent) else { return .fullBody }
        if isShare(push, of: upper, atLeast: Self.sidePercent) { return .push }
        return isShare(pull, of: upper, atLeast: Self.sidePercent) ? .pull : .upperBody
    }

    func matches(_ query: String, in catalog: ExerciseCatalog) -> Bool {
        query.isEmpty || name.localizedStandardContains(query)
            || exercises.contains { catalog[$0.exerciseID]?.name.localizedStandardContains(query) ?? false }
    }

    private func isShare(_ sets: Int, of total: Int, atLeast percent: Int) -> Bool {
        sets * Self.wholePercent >= total * percent
    }

    // Deadlifts count as back, so a leg day can hold some pulling, and a full body day can be left
    // with a single leg exercise.
    private static let lowerPercent = 60
    private static let upperPercent = 90
    /// Push or pull work in a push or pull day; the rest can be one exercise for the other side.
    private static let sidePercent = 80
    private static let wholePercent = 100
}

/// The parts of the body a routine is filed by.
private enum BodyRegion {
    case push, pull, legs
    /// Exercises such as swings, which say nothing about the rest of the routine.
    case whole

    /// `nil` for the core, which any kind of routine can end with.
    init?(_ muscles: MuscleGroup) {
        switch muscles {
        case .chest, .shoulders, .triceps: self = .push
        case .back, .biceps, .forearms: self = .pull
        case .quadriceps, .hamstrings, .glutes, .calves: self = .legs
        case .fullBody: self = .whole
        case .core: return nil
        }
    }
}

extension WeekPlan {
    /// Every live routine under its category heading, keeping the display order within each.
    /// `query` keeps the routines with it in their name, an exercise's name or the name of a place
    /// they have a version for. `first` comes before the others, so a Push day lists push routines
    /// at the top.
    public func groups(
        in catalog: ExerciseCatalog,
        matching query: String = "",
        startingWith first: RoutineCategory? = nil
    ) -> [(category: RoutineCategory, routines: [Routine])] {
        let filed = Dictionary(grouping: routines.filter { matches($0, query, in: catalog) }) {
            $0.resolvedCategory(in: catalog)
        }
        let order = [first].compactMap(\.self) + RoutineCategory.allCases.filter { $0 != first }
        return order.compactMap { category in filed[category].map { (category, $0) } }
    }

    private func matches(_ routine: Routine, _ query: String, in catalog: ExerciseCatalog) -> Bool {
        routine.matches(query, in: catalog)
            || variants(of: routine).contains { place, version in
                place.name.localizedStandardContains(query) || version.matches(query, in: catalog)
            }
    }
}
