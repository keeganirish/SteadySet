import Domain
import Foundation
import Testing

struct RoutineUpdateTests {
    private var fixture = SessionFixture()

    private func routine() throws -> Routine {
        Routine(
            id: Fixture.id(30),
            name: "Push",
            exercises: [
                RoutineExercise(id: Fixture.id(31), exerciseID: SessionFixture.bench, targetSets: 3, repRange: 5...8)
            ],
            revision: try Fixture.timestamp()
        )
    }

    @Test("Targets become the set count and heaviest weight; the rep range stays as planned")
    mutating func adoptsPerformance() throws {
        let sets = [
            try fixture.set(SessionFixture.bench, position: 0, reps: 8, pounds: 135),
            try fixture.set(SessionFixture.bench, position: 1, reps: 5, pounds: 155),
            try fixture.set(SessionFixture.bench, position: 2, reps: 6, pounds: 155),
            try fixture.set(SessionFixture.bench, position: 3, reps: 12, pounds: 155, isCompleted: false),
        ]

        let updated = try routine().updated(toMatch: sets, revision: try SessionFixture.later()) { fixture.makeID() }

        let entry = try #require(updated.exercises.first)
        #expect(entry.targetSets == 3)
        #expect(entry.repRange == 5...8)
        #expect(entry.targetWeight == sets[1].weight)
        #expect(updated.revision == (try SessionFixture.later()))
    }

    @Test("An exercise planned twice keeps both set counts, so they don't grow with every workout")
    mutating func keepsCountsOfRepeatedExercise() throws {
        var original = try routine()
        original.exercises.append(
            RoutineExercise(id: Fixture.id(32), exerciseID: SessionFixture.bench, targetSets: 2, repRange: 10...12)
        )
        let sets = try (0..<5).map { try fixture.set(SessionFixture.bench, position: $0, pounds: 155) }

        let updated = original.updated(toMatch: sets, revision: try SessionFixture.later()) { fixture.makeID() }

        #expect(updated.exercises.map(\.targetSets) == [3, 2])
        #expect(updated.exercises.map(\.targetWeight) == [sets[0].weight, sets[0].weight])
    }

    @Test("Skipped exercises keep their targets and added ones are appended")
    mutating func keepsSkippedAppendsAdded() throws {
        let original = try routine()
        let sets = [try fixture.set(SessionFixture.row, position: 0, reps: 10, pounds: 95)]

        let updated = original.updated(toMatch: sets, revision: try SessionFixture.later()) { fixture.makeID() }

        #expect(updated.exercises.first == original.exercises.first)
        #expect(updated.exercises.last?.exerciseID == SessionFixture.row)
        #expect(updated.exercises.last?.repRange == 10...10)
    }

    @Test("A zero-rep set added mid-workout can't produce a range the routine would reject")
    mutating func clampsToLimits() throws {
        let sets = [try fixture.set(SessionFixture.row, position: 0, reps: 0, pounds: 225)]

        let updated = try routine().updated(toMatch: sets, revision: try SessionFixture.later()) { fixture.makeID() }

        try updated.validate()
        #expect(updated.exercises.last?.repRange == 1...1)
    }
}
