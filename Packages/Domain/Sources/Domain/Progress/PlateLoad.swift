import Foundation

/// How to load a standard barbell to a weight with common gym plates.
public struct PlateLoad: Equatable, Sendable {
    /// Plates of one size on each side of the bar.
    public struct Plates: Equatable, Sendable {
        /// The plate's weight in the load's unit.
        public let size: Double
        /// How many go on each side.
        public let count: Int
    }

    // Quarter units keep the arithmetic in integers: the smallest plate, 1.25 kg, is five of them.
    private static let quartersPerUnit = 4.0
    private static let sides = 2
    private static let size45 = 45.0
    private static let size35 = 35.0
    private static let size25 = 25.0
    private static let size20 = 20.0
    private static let size15 = 15.0
    private static let size10 = 10.0
    private static let size5 = 5.0
    private static let size2point5 = 2.5
    private static let size1point25 = 1.25
    private static let poundPlates = [size45, size35, size25, size10, size5, size2point5]
    private static let kilogramPlates = [size25, size20, size15, size10, size5, size2point5, size1point25]

    /// The bar's weight in the load's unit.
    public let bar: Double
    /// Plates for each side, heaviest first.
    public let perSide: [Plates]
    /// How far the loaded bar falls short of the target, in the load's unit; zero when exact.
    public let shortfall: Double

    /// The bar's weight in `unit`: 45 lb or 20 kg.
    public static func bar(in unit: WeightUnit) -> Double {
        Double(equipment(for: unit).bar) / quartersPerUnit
    }

    /// Loads a 45 lb or 20 kg bar to `target` with that unit's usual plates, heaviest first.
    /// Returns `nil` when `target` is lighter than the bar.
    public init?(target: Weight, unit: WeightUnit) {
        let (barQuarters, plateQuarters) = Self.equipment(for: unit)
        let targetQuarters = Int((target.value(in: unit) * Self.quartersPerUnit).rounded())
        guard targetQuarters >= barQuarters else { return nil }
        let perSideQuarters = (targetQuarters - barQuarters) / Self.sides
        var remaining = perSideQuarters
        var perSide: [Plates] = []
        for plate in plateQuarters {
            let count = remaining / plate
            guard count > 0 else { continue }
            perSide.append(Plates(size: Double(plate) / Self.quartersPerUnit, count: count))
            remaining -= count * plate
        }
        let loaded = barQuarters + (perSideQuarters - remaining) * Self.sides
        bar = Self.bar(in: unit)
        self.perSide = perSide
        shortfall = Double(targetQuarters - loaded) / Self.quartersPerUnit
    }

    /// The bar and plate sizes, in quarter units, heaviest plate first.
    private static func equipment(for unit: WeightUnit) -> (bar: Int, plates: [Int]) {
        switch unit {
        case .pounds: (bar: quarters(size45), plates: poundPlates.map(quarters))
        case .kilograms: (bar: quarters(size20), plates: kilogramPlates.map(quarters))
        }
    }

    private static func quarters(_ size: Double) -> Int {
        Int(size * quartersPerUnit)
    }
}
