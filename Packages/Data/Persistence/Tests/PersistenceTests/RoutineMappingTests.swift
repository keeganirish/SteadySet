import Domain
import Foundation
import Testing

@testable import Persistence

struct RoutineMappingTests {
    private let start = Date(timeIntervalSince1970: 1_797_000_000)

    private func revision() throws -> HybridTimestamp {
        try #require(HybridTimestamp(encoded: StoreFixture.revision))
    }

    @Test("An exercise with every optional field set survives a round trip")
    func exerciseRoundTrips() throws {
        let exercise = Exercise(
            id: StoreFixture.exerciseID,
            name: "Leg Press",
            muscleGroup: .quadriceps,
            equipment: .machine,
            weightUnit: .kilograms,
            defaultRest: .seconds(150),
            deletedAt: start,
            revision: try revision()
        )

        #expect(try ExerciseEntity(exercise).domainValue() == exercise)
    }

    @Test("An unknown optional unit is corruption, while a missing one is just unset")
    func optionalColumns() throws {
        let entity = ExerciseEntity(
            id: StoreFixture.exerciseID,
            name: "Row",
            muscleGroup: MuscleGroup.back.rawValue,
            equipment: Equipment.cable.rawValue,
            revision: StoreFixture.revision
        )

        #expect(try entity.domainValue().weightUnit == nil)
        entity.weightUnit = "stone"
        #expect(throws: PersistenceError.corruptRecord(id: StoreFixture.exerciseID)) { try entity.domainValue() }
    }
    private func progressionRule() throws -> ProgressionRule {
        ProgressionRule(
            increaseAfter: 2,
            increment: try #require(Weight(grams: 2_268)),
            deloadAfter: 3,
            deloadPercent: 10
        )
    }

    @Test("A routine with its schedule and exercises, rules included, survives a round trip")
    func routineRoundTrips() throws {
        let rule = try progressionRule()
        let routine = Routine(
            id: StoreFixture.id(10),
            name: "Push",
            exercises: [
                RoutineExercise(
                    id: StoreFixture.id(11),
                    exerciseID: StoreFixture.exerciseID,
                    targetSets: 3,
                    repRange: 3...5,
                    targetWeight: Weight(grams: 102_058),
                    rest: .seconds(180),
                    supersetGroup: 1,
                    progression: rule
                ),
                RoutineExercise(
                    id: StoreFixture.id(12),
                    exerciseID: StoreFixture.exerciseID,
                    targetSets: 2,
                    repRange: 10...15
                ),
            ],
            weekdays: [.sunday, .thursday, .saturday],
            revision: try revision()
        )

        #expect(try RoutineEntity(routine).domainValue() == routine)
    }

    @Test("Equal routines store identical bytes, so an unchanged routine never looks edited")
    func routineEncodingIsStable() throws {
        let exercise = RoutineExercise(
            id: StoreFixture.id(11),
            exerciseID: StoreFixture.exerciseID,
            targetSets: 3,
            repRange: 5...8
        )
        let routine = Routine(id: StoreFixture.id(10), name: "Pull", exercises: [exercise], revision: try revision())

        #expect(try RoutineEntity(routine).exercises == RoutineEntity(routine).exercises)
    }

    @Test("Unreadable routine JSON is reported as corruption")
    func corruptRoutineJSON() {
        let entity = RoutineEntity(
            id: StoreFixture.id(10),
            name: "Legs",
            exercises: Data("{".utf8),
            revision: StoreFixture.revision
        )

        #expect(throws: PersistenceError.corruptRecord(id: StoreFixture.id(10))) { try entity.domainValue() }
    }

    @Test("A stored rep range whose bottom is above its top is reported as corruption")
    func invertedRepRange() {
        let exercises = """
            [{"exerciseID":"\(StoreFixture.exerciseID)","id":"\(StoreFixture.id(11))",\
            "maxReps":5,"minReps":8,"targetSets":3}]
            """
        let entity = RoutineEntity(
            id: StoreFixture.id(10),
            name: "Legs",
            exercises: Data(exercises.utf8),
            revision: StoreFixture.revision
        )

        #expect(throws: PersistenceError.corruptRecord(id: StoreFixture.id(10))) { try entity.domainValue() }
    }
}
