import Domain
import Foundation
import Testing

struct WeightIncreaseTests {
    private let completedAt = Date(timeIntervalSince1970: Fixture.startSeconds)

    private func entry(planned pounds: Double?) throws -> RoutineExercise {
        RoutineExercise(
            id: Fixture.id(1),
            exerciseID: Fixture.exerciseID,
            targetSets: 3,
            repRange: 8...12,
            targetWeight: try pounds.map { try #require(Weight($0, .pounds)) }
        )
    }

    private func session(_ pounds: Double, reps: [Int]) throws -> [WorkoutSet] {
        try reps.map { reps in
            var set = try Fixture.set(reps: reps, kilograms: 0, completedAt: completedAt)
            set.weight = try #require(Weight(pounds, .pounds))
            return set
        }
    }

    private func pounds(_ value: Double) throws -> Weight {
        try #require(Weight(value, .pounds))
    }

    @Test("Every set at the top of the range offers 2.5, 5 and 10 lb, preselecting 5 for a compound lift")
    func offersCompoundStep() throws {
        let increase = try entry(planned: 135)
            .weightIncrease(after: try session(135, reps: [12, 12, 12]), isIsolation: false, unit: .pounds)

        #expect(increase?.current == (try pounds(135)))
        #expect(increase?.steps == [try pounds(2.5), try pounds(5), try pounds(10)])
        #expect(increase?.suggested == (try pounds(5)))
        #expect(increase.flatMap { $0.raised(by: $0.suggested) } == (try pounds(140)))
    }

    @Test("Isolation lifts preselect the smallest step")
    func offersIsolationStep() throws {
        let increase = try entry(planned: 30)
            .weightIncrease(after: try session(30, reps: [12, 12, 12]), isIsolation: true, unit: .pounds)

        #expect(increase?.suggested == (try pounds(2.5)))
    }

    @Test("Kilogram steps are 1.25, 2.5 and 5 kg")
    func kilogramSteps() throws {
        let increase = try entry(planned: 135)
            .weightIncrease(after: try session(135, reps: [12, 12, 12]), isIsolation: false, unit: .kilograms)

        #expect(increase?.steps.map { $0.value(in: .kilograms) } == [1.25, 2.5, 5])
    }

    @Test("One set short of the top, or too few sets, offers nothing")
    func requiresEverySetAtTop() throws {
        let entry = try entry(planned: 135)
        let oneShort = try session(135, reps: [12, 12, 11])
        let tooFew = try session(135, reps: [12, 12])

        #expect(entry.weightIncrease(after: oneShort, isIsolation: false, unit: .pounds) == nil)
        #expect(entry.weightIncrease(after: tooFew, isIsolation: false, unit: .pounds) == nil)
    }

    @Test("Without a planned weight, the weight lifted is the starting point")
    func usesLiftedWeightWhenUnplanned() throws {
        let increase = try entry(planned: nil)
            .weightIncrease(after: try session(95, reps: [12, 12, 12]), isIsolation: false, unit: .pounds)

        #expect(increase?.current == (try pounds(95)))
    }

    @Test("Bodyweight sets and lifts below the plan offer nothing")
    func ignoresZeroAndLighter() throws {
        #expect(
            try entry(planned: nil)
                .weightIncrease(after: try session(0, reps: [12, 12, 12]), isIsolation: false, unit: .pounds) == nil
        )
        #expect(
            try entry(planned: 135)
                .weightIncrease(after: try session(125, reps: [12, 12, 12]), isIsolation: false, unit: .pounds) == nil
        )
    }

    @Test("Isolation lookups know the built-in curls and treat custom exercises as compound")
    func isolationLookup() throws {
        let curl = try #require(ExerciseLibrary.exercises.first { $0.name == "Dumbbell Curl" })
        let bench = try #require(ExerciseLibrary.exercises.first)

        #expect(ExerciseLibrary.isIsolation(curl.id))
        #expect(!ExerciseLibrary.isIsolation(bench.id))
        #expect(!ExerciseLibrary.isIsolation(Fixture.exerciseID))
    }

    @Test("Unweighted sets at the top of the range suggest a harder variation, not more weight")
    func bodyweightTopOfRange() throws {
        let entry = try entry(planned: nil)
        let topped = try session(0, reps: [12, 12, 12])

        #expect(entry.outgrewBodyweight(after: topped))
        #expect(entry.weightIncrease(after: topped, isIsolation: false, unit: .pounds) == nil)
    }

    @Test("A harder variation waits for every set to reach the top, and never applies to weighted sets")
    func bodyweightNotYet() throws {
        let entry = try entry(planned: nil)

        #expect(!entry.outgrewBodyweight(after: try session(0, reps: [12, 12, 11])))
        #expect(!entry.outgrewBodyweight(after: try session(0, reps: [12, 12])))
        #expect(!entry.outgrewBodyweight(after: try session(25, reps: [12, 12, 12])))
        #expect(!entry.outgrewBodyweight(after: []))
    }
}
