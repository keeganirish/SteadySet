import Foundation

/// A lift that's ready to go up, with the steps the person can choose from, since not every
/// gym has the smallest plates.
public struct WeightIncrease: Equatable, Sendable {
    /// The working weight the person reached the top of the rep range with.
    public let current: Weight
    /// Steps on offer, smallest first.
    public let steps: [Weight]
    /// The step to preselect: smaller for isolation lifts than for compound ones.
    public let suggested: Weight

    /// The weight after adding `step`, or `nil` if it can't be stored.
    public func raised(by step: Weight) -> Weight? {
        Weight(grams: current.grams + step.grams)
    }
}

extension RoutineExercise {
    /// Offers more weight when every working set last session reached the top of the rep
    /// range, at the planned weight or, with none planned yet, at the weight lifted.
    ///
    /// - Parameters:
    ///   - lastSession: Last session's checked-off sets of this exercise.
    ///   - isIsolation: Whether the lift moves up in the smaller step.
    ///   - unit: The unit the steps are round numbers in.
    public func weightIncrease(
        after lastSession: [WorkoutSet],
        isIsolation: Bool,
        unit: WeightUnit
    ) -> WeightIncrease? {
        let working = lastSession.filter { $0.kind == .working && $0.completedAt != nil && $0.deletedAt == nil }
        guard let lightest = working.map(\.weight).min(), lightest > .zero else { return nil }
        var measured = self
        measured.targetWeight = targetWeight ?? lightest
        let suggested = WeightStep.suggested(isIsolation: isIsolation, in: unit)
        // Only increases are offered, so this rule's deload settings never apply.
        let rule = ProgressionRule(increaseAfter: 1, increment: suggested, deloadAfter: 1, deloadPercent: 0)
        guard case .increase = rule.suggestion(for: measured, sessions: [working]),
            let current = measured.targetWeight
        else { return nil }
        return WeightIncrease(current: current, steps: WeightStep.steps(in: unit), suggested: suggested)
    }
}

extension RoutineExercise {
    /// Whether to suggest a harder variation or another set: every working set last session was
    /// unweighted and reached the top of the rep range, so adding weight isn't the next step.
    public func outgrewBodyweight(after lastSession: [WorkoutSet]) -> Bool {
        let working = lastSession.filter { $0.kind == .working && $0.completedAt != nil && $0.deletedAt == nil }
        guard !working.isEmpty, working.allSatisfy({ $0.weight == .zero }) else { return false }
        var measured = self
        measured.targetWeight = .zero
        // Only whether the range was topped matters, so the rule never moves a weight.
        let rule = ProgressionRule(increaseAfter: 1, increment: .zero, deloadAfter: 1, deloadPercent: 0)
        guard case .increase = rule.suggestion(for: measured, sessions: [working]) else { return false }
        return true
    }
}

/// Round-number weight steps in each unit.
enum WeightStep {
    private static let smallPounds = 2.5
    private static let mediumPounds = 5.0
    private static let largePounds = 10.0
    private static let smallKilograms = 1.25
    private static let mediumKilograms = 2.5
    private static let largeKilograms = 5.0
    private static let poundSteps = [smallPounds, mediumPounds, largePounds]
    private static let kilogramSteps = [smallKilograms, mediumKilograms, largeKilograms]

    static func steps(in unit: WeightUnit) -> [Weight] {
        let values = unit == .pounds ? poundSteps : kilogramSteps
        return values.compactMap { Weight($0, unit) }
    }

    /// The smallest step for isolation lifts, the middle one for compound lifts.
    static func suggested(isIsolation: Bool, in unit: WeightUnit) -> Weight {
        let steps = steps(in: unit)
        return (isIsolation ? steps.first : steps.dropFirst().first) ?? .zero
    }
}
