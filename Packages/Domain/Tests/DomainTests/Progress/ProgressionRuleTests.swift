import Domain
import Foundation
import Testing

struct ProgressionRuleTests {
    private let completedAt = Date(timeIntervalSince1970: 1_797_000_000)

    private func rule(increment kilograms: Double = 2.5) throws -> ProgressionRule {
        ProgressionRule(
            increaseAfter: 2,
            increment: try #require(Weight(kilograms, .kilograms)),
            deloadAfter: 2,
            deloadPercent: 10
        )
    }

    private func target(_ weight: Weight?) -> RoutineExercise {
        RoutineExercise(
            id: Fixture.id(1),
            exerciseID: Fixture.exerciseID,
            targetSets: 3,
            repRange: 3...5,
            targetWeight: weight
        )
    }

    private func target(kilograms: Double) throws -> RoutineExercise {
        target(try weight(kilograms))
    }

    /// Three working sets at `kilograms`, with the given reps.
    private func session(_ kilograms: Double, reps: [Int], kind: SetKind = .working) throws -> [WorkoutSet] {
        try reps.map { try Fixture.set(reps: $0, kilograms: kilograms, kind: kind, completedAt: completedAt) }
    }

    private func weight(_ kilograms: Double) throws -> Weight {
        try #require(Weight(kilograms, .kilograms))
    }

    @Test("Hitting every rep in two sessions in a row adds the increment")
    func increasesAfterSuccesses() throws {
        let sessions = [try session(100, reps: [5, 5, 5]), try session(100, reps: [5, 6, 5])]

        let suggestion = try rule().suggestion(for: try target(kilograms: 100), sessions: sessions)

        #expect(suggestion == .increase(to: try weight(102.5)))
    }

    @Test("One success isn't enough yet")
    func holdsAfterOneSuccess() throws {
        let sessions = [try session(100, reps: [5, 5, 5]), try session(100, reps: [5, 5, 4])]

        let suggestion = try rule().suggestion(for: try target(kilograms: 100), sessions: sessions)

        #expect(suggestion == .hold(at: try weight(100)))
    }

    @Test("Reps inside the range hold the weight, however many sessions in a row")
    func holdsWithinRange() throws {
        let sessions = [try session(100, reps: [5, 4, 4]), try session(100, reps: [4, 4, 3])]

        let suggestion = try rule().suggestion(for: try target(kilograms: 100), sessions: sessions)

        #expect(suggestion == .hold(at: try weight(100)))
    }

    @Test("Falling below the range in two sessions in a row deloads by the percentage")
    func deloadsAfterMisses() throws {
        let sessions = [try session(100, reps: [5, 4, 2]), try session(100, reps: [5, 2, 4])]

        let suggestion = try rule().suggestion(for: try target(kilograms: 100), sessions: sessions)

        #expect(suggestion == .deload(to: try weight(90)))
    }

    @Test("A deload in pounds rounds to a loadable weight")
    func deloadRoundsToIncrement() throws {
        let fivePounds = try #require(Weight(5, .pounds))
        let rule = ProgressionRule(increaseAfter: 2, increment: fivePounds, deloadAfter: 1, deloadPercent: 10)
        let planned = try #require(Weight(225, .pounds))
        let target = target(planned)

        let suggestion = rule.suggestion(for: target, sessions: [try session(102.058, reps: [5, 5, 2])])

        // 225 lb − 10% = 202.5 lb, which no plates make; the nearest 5 lb step below is 200.
        guard case .deload(let deloaded) = suggestion else {
            Issue.record("Expected a deload, got \(String(describing: suggestion))")
            return
        }
        #expect(abs(deloaded.value(in: .pounds) - 200) < 0.01)
    }

    @Test("A zero increment, which validation rejects, still deloads instead of dividing by zero")
    func zeroIncrementDeloadsUnrounded() throws {
        let sessions = [try session(100, reps: [2, 2, 2]), try session(100, reps: [2, 2, 2])]

        let suggestion = try rule(increment: 0).suggestion(for: try target(kilograms: 100), sessions: sessions)

        #expect(suggestion == .deload(to: try weight(90)))
    }

    @Test("Too few working sets never earns an increase, even at the top of the range")
    func tooFewSetsHolds() throws {
        let sessions = [try session(100, reps: [5, 5]), try session(100, reps: [5, 5])]

        let suggestion = try rule().suggestion(for: try target(kilograms: 100), sessions: sessions)

        #expect(suggestion == .hold(at: try weight(100)))
    }

    @Test("Sessions at the previous, lighter weight don't count towards the next increase")
    func olderWeightDoesNotCount() throws {
        let sessions = [try session(102.5, reps: [5, 5, 5]), try session(100, reps: [5, 5, 5])]

        let suggestion = try rule().suggestion(for: try target(kilograms: 102.5), sessions: sessions)

        #expect(suggestion == .hold(at: try weight(102.5)))
    }

    @Test("A session with only warm-ups, as when the exercise was skipped, is ignored")
    func skippedSessionIsIgnored() throws {
        let sessions = [
            try session(100, reps: [5, 5, 5]),
            try session(60, reps: [10], kind: .warmUp),
            try session(100, reps: [5, 5, 5]),
        ]

        let suggestion = try rule().suggestion(for: try target(kilograms: 100), sessions: sessions)

        #expect(suggestion == .increase(to: try weight(102.5)))
    }

    @Test("Mixed recent results hold the weight")
    func mixedResultsHold() throws {
        let sessions = [try session(100, reps: [5, 5, 3]), try session(100, reps: [5, 5, 5])]

        let suggestion = try rule().suggestion(for: try target(kilograms: 100), sessions: sessions)

        #expect(suggestion == .hold(at: try weight(100)))
    }

    @Test("No history holds the planned weight")
    func noHistoryHolds() throws {
        #expect(try rule().suggestion(for: try target(kilograms: 100), sessions: []) == .hold(at: try weight(100)))
    }

    @Test("Without a planned weight there's nothing to progress from")
    func noTargetWeight() throws {
        #expect(try rule().suggestion(for: target(nil), sessions: [try session(100, reps: [5, 5, 5])]) == nil)
    }

    @Test("An increase past the heaviest valid weight holds instead")
    func increaseBeyondMaximumHolds() throws {
        let sessions = [try session(2_000, reps: [5, 5, 5]), try session(2_000, reps: [5, 5, 5])]

        let suggestion = try rule().suggestion(for: target(Weight.maximum), sessions: sessions)

        #expect(suggestion == .hold(at: Weight.maximum))
    }

    @Test("A rule with no increment can't be saved")
    func rejectsZeroIncrement() throws {
        #expect(throws: ValidationError(field: .increment)) { try rule(increment: 0).validate() }
    }

    @Test("A deload of half or more is rejected", arguments: [0, 51])
    func rejectsExtremeDeload(percent: Int) throws {
        var rule = try rule()
        rule.deloadPercent = percent

        #expect(throws: ValidationError(field: .deloadPercent)) { try rule.validate() }
    }

    @Test("Session thresholds must be between one and ten")
    func rejectsSessionThresholds() throws {
        var increase = try rule()
        increase.increaseAfter = 0
        var deload = try rule()
        deload.deloadAfter = 11

        #expect(throws: ValidationError(field: .increaseAfter)) { try increase.validate() }
        #expect(throws: ValidationError(field: .deloadAfter)) { try deload.validate() }
    }

    @Test("A routine exercise is only valid if its rule is")
    func routineExerciseChecksRule() throws {
        var entry = try target(kilograms: 100)
        entry.progression = try rule(increment: 0)

        #expect(throws: ValidationError(field: .increment)) { try entry.validate() }
    }
}
