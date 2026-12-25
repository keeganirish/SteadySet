import Testing

@testable import DesignSystem

struct TrendChartTests {
    @Test("The scale leaves room on both sides of the values")
    func rangeHasMargins() {
        #expect(TrendChart.range(of: [100, 140, 120]) == 90...150)
    }

    @Test("A single value or equal values still get a scale", arguments: [[200.0], [200, 200]])
    func rangeOfEqualValues(values: [Double]) {
        #expect(TrendChart.range(of: values) == 195...205)
    }

    @Test("The scale never goes below zero", arguments: [[], [0.0], [1, 50]])
    func rangeStaysAboveZero(values: [Double]) {
        let range = TrendChart.range(of: values)
        #expect(range.lowerBound == 0)
        #expect(range.upperBound > 0)
    }
}
