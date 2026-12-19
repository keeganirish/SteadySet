import Domain
import Foundation
import Testing

struct WarmUpTests {
    private func ramp(_ value: Double, _ unit: WeightUnit, barbell: Bool = true) throws -> [Double] {
        WarmUp.sets(to: try #require(Weight(value, unit)), unit: unit, isBarbell: barbell)
            .map { $0.weight.value(in: unit).rounded() }
    }

    @Test("A barbell lift ramps from the empty bar through 40, 60 and 80 percent")
    func barbellRamp() throws {
        let sets = WarmUp.sets(to: try #require(Weight(225, .pounds)), unit: .pounds, isBarbell: true)

        #expect(sets.map { $0.weight.value(in: .pounds).rounded() } == [45, 90, 135, 180])
        #expect(sets.map(\.reps) == [10, 5, 3, 2])
    }

    @Test("Weights round down to plate pairs, and repeats or steps under the bar are dropped")
    func rounding() throws {
        #expect(try ramp(100, .kilograms) == [20, 40, 60, 80])
        #expect(try ramp(95, .pounds) == [45, 55, 75])
        #expect(try ramp(45, .pounds).isEmpty)
    }

    @Test("Dumbbells and machines start at 40 percent")
    func withoutBar() throws {
        #expect(try ramp(50, .pounds, barbell: false) == [20, 30, 40])
    }
}
