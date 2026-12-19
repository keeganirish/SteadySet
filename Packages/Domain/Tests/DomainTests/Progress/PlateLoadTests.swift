import Domain
import Foundation
import Testing

struct PlateLoadTests {
    private func load(_ value: Double, _ unit: WeightUnit) throws -> PlateLoad? {
        PlateLoad(target: try #require(Weight(value, unit)), unit: unit)
    }

    @Test("Pounds load a 45 lb bar heaviest plate first, grouped by size")
    func pounds() throws {
        let load = try #require(try load(185, .pounds))

        #expect(load.bar == 45)
        #expect(load.perSide.map(\.size) == [45, 25])
        #expect(load.perSide.map(\.count) == [1, 1])
        #expect(load.shortfall == 0)
        #expect(try #require(try self.load(315, .pounds)).perSide.map(\.count) == [3])
    }

    @Test("Kilograms load a 20 kg bar down to 1.25 kg plates")
    func kilograms() throws {
        let load = try #require(try load(102.5, .kilograms))

        #expect(load.bar == 20)
        #expect(load.perSide.map(\.size) == [25, 15, 1.25])
        #expect(load.shortfall == 0)
    }

    @Test("A weight the plates can't make reports the shortfall; one under the bar has no load")
    func shortfallAndTooLight() throws {
        let load = try #require(try load(137, .pounds))

        #expect(load.perSide.map(\.size) == [45])
        #expect(load.shortfall == 2)
        #expect(try self.load(40, .pounds) == nil)
        #expect(PlateLoad.bar(in: .kilograms) == 20)
    }
}
