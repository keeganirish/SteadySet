import Domain
import Foundation
import Testing

@testable import Persistence

struct WorkoutMappingTests {
    private let start = Date(timeIntervalSince1970: 1_797_000_000)

    private func revision() throws -> HybridTimestamp {
        try #require(HybridTimestamp(encoded: StoreFixture.revision))
    }

    @Test("A workout survives a round trip")
    func workoutRoundTrips() throws {
        let workout = Workout(
            id: StoreFixture.workoutID,
            routineID: StoreFixture.exerciseID,
            startedAt: start,
            endedAt: start.addingTimeInterval(3_600),
            utcOffsetSeconds: -28_800,
            note: "Felt strong",
            revision: try revision()
        )

        #expect(try WorkoutEntity(workout).domainValue() == workout)
    }

    @Test("A set keeps its exact grams, kind and RPE through a round trip")
    func setRoundTrips() throws {
        let set = WorkoutSet(
            id: StoreFixture.setID,
            workoutID: StoreFixture.workoutID,
            exerciseID: StoreFixture.exerciseID,
            position: 3,
            kind: .failure,
            reps: 7,
            weight: try #require(Weight(grams: 102_058)),
            rpe: 9.5,
            note: "Grip gave out",
            completedAt: start,
            revision: try revision()
        )

        #expect(try WorkoutSetEntity(set).domainValue() == set)
    }

    @Test("An unknown stored set kind is reported as corruption, not read as a default")
    func unknownKindIsCorrupt() throws {
        let entity = WorkoutSetEntity(
            id: StoreFixture.setID,
            workoutID: StoreFixture.workoutID,
            exerciseID: StoreFixture.exerciseID,
            kind: "superDuperSet",
            revision: StoreFixture.revision
        )

        #expect(throws: PersistenceError.corruptRecord(id: StoreFixture.setID)) { try entity.domainValue() }
    }

    @Test("A negative stored weight is reported as corruption")
    func negativeGramsAreCorrupt() throws {
        let entity = WorkoutSetEntity(
            id: StoreFixture.setID,
            workoutID: StoreFixture.workoutID,
            exerciseID: StoreFixture.exerciseID,
            kind: SetKind.working.rawValue,
            revision: StoreFixture.revision
        )
        entity.grams = -1

        #expect(throws: PersistenceError.corruptRecord(id: StoreFixture.setID)) { try entity.domainValue() }
    }

    @Test("An unreadable revision is reported as corruption")
    func badRevisionIsCorrupt() throws {
        let entity = WorkoutEntity(id: StoreFixture.workoutID, startedAt: start, revision: "yesterday")

        #expect(throws: PersistenceError.corruptRecord(id: StoreFixture.workoutID)) { try entity.domainValue() }
    }
}
