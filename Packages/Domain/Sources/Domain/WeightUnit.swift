/// The unit a person reads and types weights in. Storage is always grams.
public enum WeightUnit: String, CaseIterable, Sendable {
    case kilograms = "kg"
    case pounds = "lb"

    // Defined here rather than taken from UnitMass: swift-corelibs-foundation uses 0.453592 kg
    // for a pound, so the same typed value would store different grams on Linux and Apple platforms.
    private static let gramsPerKilogram = 1_000.0
    private static let gramsPerPound = 453.592_37

    var gramsPerUnit: Double {
        switch self {
        case .kilograms: Self.gramsPerKilogram
        case .pounds: Self.gramsPerPound
        }
    }
}
