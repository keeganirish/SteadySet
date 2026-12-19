import Domain
import Testing

struct WeightTests {
    // The international avoirdupois pound, exact by definition.
    private static let gramsPerPound = 453.592_37
    private static let maximumRoundingGrams = 0.5

    @Test("A kilogram value is stored exactly")
    func kilogramsAreExact() throws {
        let weight = try #require(Weight(100, .kilograms))

        #expect(weight.grams == 100_000)
        #expect(weight.value(in: .kilograms) == 100)
    }

    @Test("Pounds round to the nearest gram")
    func poundsRoundToNearestGram() throws {
        // 225 lb × 453.59237 g/lb = 102,058.28 g
        let weight = try #require(Weight(225, .pounds))

        #expect(weight.grams == 102_058)
    }

    @Test(
        "Plate-loadable pound values are stored within half a gram",
        arguments: Array(stride(from: 0.0, through: 1_000, by: 2.5))
    )
    func poundsRoundTrip(pounds: Double) throws {
        let weight = try #require(Weight(pounds, .pounds))

        #expect(abs(Double(weight.grams) - pounds * Self.gramsPerPound) <= Self.maximumRoundingGrams)
    }

    @Test(
        "Plate-loadable kilogram values are stored exactly",
        arguments: Array(stride(from: 0.0, through: 500, by: 1.25))
    )
    func kilogramsRoundTrip(kilograms: Double) throws {
        let weight = try #require(Weight(kilograms, .kilograms))

        #expect(weight.value(in: .kilograms) == kilograms)
    }

    @Test("Re-entering a converted value stores the same grams, so unit toggles never drift")
    func unitToggleDoesNotDrift() throws {
        let original = try #require(Weight(100, .kilograms))

        let viaPounds = try #require(Weight(original.value(in: .pounds), .pounds))

        #expect(viaPounds == original)
    }

    @Test(
        "Invalid typed values are rejected instead of stored",
        arguments: [-1, .nan, .infinity, -.infinity, 1e300, 2_001]
    )
    func rejectsInvalidValues(kilograms: Double) {
        #expect(Weight(kilograms, .kilograms) == nil)
    }

    @Test("Stored grams outside the valid range are rejected")
    func rejectsOutOfRangeGrams() {
        #expect(Weight(grams: -1) == nil)
        #expect(Weight(grams: Weight.maximum.grams + 1) == nil)
        #expect(Weight(grams: Weight.maximum.grams) == Weight.maximum)
    }

    @Test("Weights order by mass regardless of the unit they were typed in")
    func ordersByMass() throws {
        let hundredPounds = try #require(Weight(100, .pounds))
        let fiftyKilograms = try #require(Weight(50, .kilograms))

        #expect(hundredPounds < fiftyKilograms)
    }

    @Test("Totals above the weight limit, such as volume, convert to either unit")
    func convertsLargeTotals() {
        let grams = Weight.maximum.grams * 3

        #expect(WeightUnit.kilograms.amount(ofGrams: grams) == Double(grams) / 1_000)
        #expect(WeightUnit.pounds.amount(ofGrams: 45_359_237) == 100_000)
    }
}
