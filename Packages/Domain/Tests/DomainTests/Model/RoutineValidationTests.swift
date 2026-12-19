import Domain
import Foundation
import Testing

struct RoutineValidationTests {
    @Test("Exercise names can't be blank or whitespace", arguments: ["", "   ", "\n"])
    func rejectsBlankExerciseName(name: String) throws {
        let exercise = Exercise(
            id: Fixture.id(1),
            name: name,
            muscleGroup: .chest,
            equipment: .barbell,
            revision: try Fixture.timestamp()
        )

        #expect(throws: ValidationError(field: .name)) { try exercise.validate() }
    }

    @Test("Rest longer than an hour is a typo", arguments: [Duration.seconds(-1), .seconds(3_601)])
    func rejectsUnrealisticRest(rest: Duration) throws {
        let exercise = Exercise(
            id: Fixture.id(1),
            name: "Bench Press",
            muscleGroup: .chest,
            equipment: .barbell,
            defaultRest: rest,
            revision: try Fixture.timestamp()
        )

        #expect(throws: ValidationError(field: .rest)) { try exercise.validate() }
    }

    @Test("A routine is only valid if every exercise in it is")
    func routineChecksItsExercises() throws {
        let valid = RoutineExercise(id: Fixture.id(2), exerciseID: Fixture.id(3), targetSets: 3, repRange: 5...8)
        var invalid = valid
        invalid.targetSets = 0
        let routine = Routine(
            id: Fixture.id(1),
            name: "Push",
            exercises: [valid, invalid],
            revision: try Fixture.timestamp()
        )

        #expect(throws: ValidationError(field: .targetSets)) { try routine.validate() }
    }

    @Test("A rep range must start at one rep or more")
    func rejectsZeroRepTarget() {
        let entry = RoutineExercise(id: Fixture.id(2), exerciseID: Fixture.id(3), targetSets: 3, repRange: 0...5)

        #expect(throws: ValidationError(field: .targetReps)) { try entry.validate() }
    }
}

struct RoutineRestTests {
    private let exercise = Exercise(
        id: Fixture.id(3),
        name: "Bench Press",
        muscleGroup: .chest,
        equipment: .barbell,
        defaultRest: .seconds(150),
        revision: HybridLogicalClock(node: Fixture.id(9)).latest
    )

    @Test("Rest comes from the routine first, then the exercise, then the person's default")
    func restPrecedence() {
        var entry = RoutineExercise(id: Fixture.id(2), exerciseID: Fixture.id(3), targetSets: 3, repRange: 5...8)

        #expect(entry.rest(for: nil, default: .seconds(120)) == .seconds(120))
        #expect(entry.rest(for: exercise, default: .seconds(120)) == .seconds(150))
        entry.rest = .seconds(60)
        #expect(entry.rest(for: exercise, default: .seconds(120)) == .seconds(60))
    }
}
