import Domain
import Foundation
import Testing

struct PersonalRecordTests {
    private let completedAt = Date(timeIntervalSince1970: 1_797_000_000)

    private func logged(_ id: UInt8, _ kilograms: Double, reps: Int, kind: SetKind = .working) throws -> WorkoutSet {
        try Fixture.set(reps: reps, kilograms: kilograms, kind: kind, id: Fixture.id(id), completedAt: completedAt)
    }

    @Test("Beating every earlier set on load, estimate and volume sets three records")
    func heavierSetBeatsAll() throws {
        let history = [try logged(1, 100, reps: 5), try logged(2, 100, reps: 5)]

        let records = PersonalRecord.achieved(by: try logged(3, 105, reps: 5), comparedWith: history)

        #expect(records == [.heaviestWeight, .estimatedOneRepMax, .setVolume])
    }

    @Test("More reps at a weight already lifted is a rep record")
    func moreRepsAtSameWeight() throws {
        let history = [try logged(1, 100, reps: 5), try logged(2, 110, reps: 3)]

        let records = PersonalRecord.achieved(by: try logged(3, 100, reps: 6), comparedWith: history)

        #expect(records.contains(.mostRepsAtWeight))
        #expect(!records.contains(.heaviestWeight))
    }

    @Test("The first set of an exercise has nothing to beat")
    func firstSetSetsNoRecords() throws {
        let records = PersonalRecord.achieved(by: try logged(1, 100, reps: 5), comparedWith: [])

        #expect(records.isEmpty)
    }

    @Test("Warm-ups neither set records nor count as the bar to beat")
    func warmUpsAreIgnored() throws {
        let heavyWarmUp = try logged(1, 140, reps: 1, kind: .warmUp)
        let earlierWorkSet = try logged(2, 100, reps: 5)

        let asCandidate = PersonalRecord.achieved(
            by: try logged(3, 150, reps: 1, kind: .warmUp),
            comparedWith: [earlierWorkSet]
        )
        let asHistory = PersonalRecord.achieved(
            by: try logged(4, 120, reps: 1),
            comparedWith: [heavyWarmUp, earlierWorkSet]
        )

        #expect(asCandidate.isEmpty)
        #expect(asHistory.contains(.heaviestWeight))
    }

    @Test("Deleted and unchecked sets don't count as the bar to beat")
    func deletedAndPlannedSetsAreIgnored() throws {
        var deleted = try logged(1, 200, reps: 5)
        deleted.deletedAt = completedAt
        var planned = try logged(2, 200, reps: 5)
        planned.completedAt = nil

        let records = PersonalRecord.achieved(
            by: try logged(4, 105, reps: 5),
            comparedWith: [deleted, planned, try logged(3, 100, reps: 5)]
        )

        #expect(records.contains(.heaviestWeight))
    }

    @Test("Sets of other exercises are never compared")
    func otherExercisesAreIgnored() throws {
        var otherExercise = try logged(1, 300, reps: 5)
        otherExercise.exerciseID = Fixture.id(99)

        let records = PersonalRecord.achieved(
            by: try logged(3, 105, reps: 5),
            comparedWith: [otherExercise, try logged(2, 100, reps: 5)]
        )

        #expect(records.contains(.heaviestWeight))
    }

    @Test("Re-checking a set already in history doesn't compare it with itself")
    func setIsNotComparedWithItself() throws {
        let set = try logged(1, 100, reps: 5)

        #expect(PersonalRecord.achieved(by: set, comparedWith: [set]).isEmpty)
    }

    @Test("High-rep sets can set volume records but have no reliable 1RM estimate")
    func highRepSetHasNoEstimate() throws {
        let records = PersonalRecord.achieved(
            by: try logged(2, 60, reps: 20),
            comparedWith: [try logged(1, 100, reps: 5)]
        )

        #expect(records == [.setVolume])
    }
}
