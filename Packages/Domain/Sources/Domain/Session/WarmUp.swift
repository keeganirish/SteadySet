import Foundation

/// One suggested warm-up set.
public struct WarmUpSet: Equatable, Sendable {
    /// The weight to load.
    public let weight: Weight
    /// Reps to do.
    public let reps: Int
}

/// Warm-up sets that ramp to the first working weight, so the heaviest lift of the day isn't
/// the first one the body does.
public enum WarmUp {
    private static let light = (fraction: 0.4, reps: 5)
    private static let medium = (fraction: 0.6, reps: 3)
    private static let heavy = (fraction: 0.8, reps: 2)
    private static let ramp = [light, medium, heavy]
    private static let emptyBarReps = 10
    private static let poundStep = 5.0
    private static let kilogramStep = 2.5
    private static let quartersPerUnit = 4.0

    /// Sets at 40, 60 and 80 percent of `working`, for 5, 3 and 2 reps, rounded down to what a
    /// pair of the smallest common plates allows (5 lb or 2.5 kg). A barbell lift starts with
    /// the empty bar for 10. Steps that round to the same weight as the one before, or reach
    /// `working`, are left out, so a light working weight gets fewer warm-ups or none.
    public static func sets(to working: Weight, unit: WeightUnit, isBarbell: Bool) -> [WarmUpSet] {
        let step = unit == .pounds ? poundStep : kilogramStep
        // Grams don't convert to whole pounds exactly; snapping to a quarter unit keeps 225 lb at 225.
        let target = (working.value(in: unit) * quartersPerUnit).rounded() / quartersPerUnit
        var sets: [WarmUpSet] = []
        var floor = 0.0
        if isBarbell {
            floor = PlateLoad.bar(in: unit)
            guard target > floor, let bar = Weight(floor, unit) else { return [] }
            sets.append(WarmUpSet(weight: bar, reps: emptyBarReps))
        }
        for (fraction, reps) in ramp {
            let value = (target * fraction / step).rounded(.down) * step
            guard value > floor, value < target, let weight = Weight(value, unit) else { continue }
            sets.append(WarmUpSet(weight: weight, reps: reps))
            floor = value
        }
        return sets
    }
}
