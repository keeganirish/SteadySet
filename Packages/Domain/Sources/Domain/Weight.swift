/// A weight stored as whole grams, so sums and comparisons are exact whichever unit the person uses.
///
/// Converting to pounds or kilograms happens only for display and input; arithmetic never
/// runs on display values, which is what stops 100 kg drifting to 99.99 kg after a unit toggle.
public struct Weight: Hashable, Comparable, Sendable {
    /// Heavier than any plausible lift or body weight; anything above it is a typo or corrupt data.
    public static let maximum = Self(uncheckedGrams: maximumGrams)

    /// Nothing lifted, as for a bodyweight set or an exercise never logged.
    public static let zero = Self(uncheckedGrams: 0)

    private static let maximumGrams = 2_000_000

    /// The canonical stored value.
    public let grams: Int

    /// Returns `nil` when `grams` is negative or above ``maximum``.
    public init?(grams: Int) {
        guard (0...Self.maximumGrams).contains(grams) else { return nil }
        self.grams = grams
    }

    /// Converts a typed value to the nearest gram, or returns `nil` if it isn't a valid weight.
    public init?(_ value: Double, _ unit: WeightUnit) {
        let grams = (value * unit.gramsPerUnit).rounded()
        // Checked as a Double first so NaN, infinity and huge values never reach Int(_:), which traps.
        guard grams.isFinite, (0...Double(Self.maximumGrams)).contains(grams) else { return nil }
        self.grams = Int(grams)
    }

    private init(uncheckedGrams: Int) {
        grams = uncheckedGrams
    }

    /// The weight expressed in `unit`, unrounded; round it when formatting, not before.
    public func value(in unit: WeightUnit) -> Double {
        Double(grams) / unit.gramsPerUnit
    }

    /// Lighter weights sort first.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.grams < rhs.grams
    }
}
