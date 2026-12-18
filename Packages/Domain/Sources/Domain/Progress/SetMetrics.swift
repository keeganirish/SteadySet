extension WorkoutSet {
    // Epley loses accuracy past about a dozen reps; beyond that the estimate would mislead.
    private static let estimableReps = 1...12
    private static let epleyRepDivisor = 30.0

    /// Estimated one-rep max using the Epley formula, or `nil` when the set has too many reps,
    /// no reps or no load to estimate from.
    public var estimatedOneRepMax: Weight? {
        guard Self.estimableReps.contains(reps), weight.grams > 0 else { return nil }
        // A true single is its own one-rep max; Epley would inflate it by 3%.
        guard reps > 1 else { return weight }
        let grams = (Double(weight.grams) * (1 + Double(reps) / Self.epleyRepDivisor)).rounded()
        return Weight(grams: Int(grams))
    }

    /// Weight × reps in gram-reps; a plain `Int` because session volume easily exceeds ``Weight/maximum``.
    public var volumeInGrams: Int {
        weight.grams * reps
    }
}
