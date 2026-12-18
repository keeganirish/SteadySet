import Domain
import Testing

struct SetMetricsTests {
    @Test("Epley estimate: 100 kg × 10 is about 133.3 kg")
    func epleyEstimate() throws {
        let set = try Fixture.set(reps: 10, kilograms: 100)

        // 100,000 g × (1 + 10 / 30) = 133,333.3 g
        #expect(set.estimatedOneRepMax?.grams == 133_333)
    }

    @Test("A single is its own one-rep max")
    func singleIsItsOwnMax() throws {
        let set = try Fixture.set(reps: 1, kilograms: 100)

        #expect(set.estimatedOneRepMax == set.weight)
    }

    @Test("No estimate without load, without reps, or past twelve reps", arguments: [(0, 100.0), (5, 0), (13, 100)])
    func noEstimate(reps: Int, kilograms: Double) throws {
        let set = try Fixture.set(reps: reps, kilograms: kilograms)

        #expect(set.estimatedOneRepMax == nil)
    }

    @Test("An estimate beyond the heaviest valid weight is no estimate")
    func estimateBeyondMaximum() throws {
        let set = try Fixture.set(reps: 12, kilograms: 2_000)

        #expect(set.estimatedOneRepMax == nil)
    }

    @Test("Volume is weight × reps in gram-reps")
    func volume() throws {
        let set = try Fixture.set(reps: 8, kilograms: 100)

        #expect(set.volumeInGrams == 800_000)
    }
}
