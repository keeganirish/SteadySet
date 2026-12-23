import Domain
import DomainTestDoubles
import Foundation
import Testing

struct ReceivedWorkoutsTests {
    private let bench: Exercise
    private let sled: Exercise
    private let revision: HybridTimestamp

    init() throws {
        revision = try Fixture.timestamp()
        bench = try #require(ExerciseLibrary.exercises.first)
        sled = Exercise(
            id: Fixture.id(200),
            name: "Sled Push",
            muscleGroup: .quadriceps,
            equipment: .machine,
            defaultRest: .seconds(75),
            revision: revision
        )
    }

    @Test("A friend gets the plan without weights, place or IDs")
    func leavesOutPrivateDetails() {
        var routine = push([entry(bench, weight: Weight(grams: 100_000)), entry(sled)])
        routine.gymProfileID = Fixture.id(9)

        let shared = SharedRoutine(routine, on: [.monday], in: ExerciseCatalog([bench, sled]))

        let movement = CustomMovement(name: "Sled Push", muscleGroup: .quadriceps, equipment: .machine)
        let expected = [
            SharedExercise(movement: .builtIn(bench.id), targetSets: 3, repRange: 8...12, rest: bench.defaultRest),
            SharedExercise(movement: .custom(movement), targetSets: 3, repRange: 8...12, rest: sled.defaultRest),
        ]
        #expect(shared == SharedRoutine(name: "Push", weekdays: [.monday], exercises: expected))
    }

    @Test("A new workout arrives with new IDs, no weights, and the exercise it needs")
    func receivesNewWorkout() throws {
        let sent = push([entry(bench, weight: Weight(grams: 100_000)), entry(sled)])

        let received = receive(sent, owned: [], catalog: ExerciseLibrary.exercises)

        let routine = try #require(received.routines.first)
        let exercise = try #require(received.newExercises.first)
        #expect(routine.isNew && routine.weekdays == [.monday])
        #expect(routine.routine.id != sent.id && exercise.id != sled.id)
        #expect(exercise.name == "Sled Push")
        #expect(routine.routine.exercises.map(\.exerciseID) == [bench.id, exercise.id])
        #expect(routine.routine.exercises.map(\.targetWeight) == [nil, nil])
        #expect(routine.routine.exercises.map(\.rest) == [nil, sled.defaultRest])
    }

    @Test("An exercise with the same name, muscle and equipment is reused, unless it was deleted")
    func reusesExercise() {
        var own = sled
        own.name = "sled push"
        var deleted = own
        deleted.deletedAt = Date(timeIntervalSince1970: Fixture.startSeconds)

        let reused = receive(push([entry(sled)]), owned: [], catalog: [own])
        let recreated = receive(push([entry(sled)]), owned: [], catalog: [deleted])

        #expect(reused.newExercises.isEmpty)
        #expect(reused.routines.first?.routine.exercises.first?.exerciseID == own.id)
        #expect(recreated.newExercises.map(\.name) == ["Sled Push"])
    }

    @Test("A workout the person already has isn't added again")
    func recognisesOwnedWorkout() {
        let owned = push([entry(bench)])

        let received = receive(owned, owned: [owned], catalog: [bench])

        #expect(received.routines.map(\.isNew) == [false])
        #expect(received.routines.map(\.routine) == [owned])
    }

    @Test("A different workout with a taken name gets a number, and opening its link again finds it")
    func numbersTakenName() throws {
        let owned = push([entry(sled)])
        let sent = push([entry(bench)])
        let catalog = [bench, sled]

        let first = try #require(receive(sent, owned: [owned], catalog: catalog).routines.first)
        let again = receive(sent, owned: [owned, first.routine], catalog: catalog)

        #expect(first.isNew && first.routine.name == "Push 2")
        #expect(again.routines.map(\.isNew) == [false])
        #expect(again.routines.map(\.routine) == [first.routine])
    }

    @Test("A numbered name stays within the length the app accepts")
    func numbersLongName() throws {
        let longest = String(repeating: "P", count: 100)
        var owned = push([entry(sled)])
        owned.name = longest
        var sent = push([entry(bench)])
        sent.name = longest

        let received = try #require(receive(sent, owned: [owned], catalog: [bench, sled]).routines.first)

        try received.routine.validate()
        #expect(received.routine.name.hasSuffix("P 2"))
    }

    private func push(_ exercises: [RoutineExercise]) -> Routine {
        Routine(id: Fixture.id(100), name: "Push", exercises: exercises, revision: revision)
    }

    private func entry(_ exercise: Exercise, weight: Weight? = nil) -> RoutineExercise {
        RoutineExercise(
            id: Fixture.id(101),
            exerciseID: exercise.id,
            targetSets: 3,
            repRange: 8...12,
            targetWeight: weight
        )
    }

    /// Sends `routine` from a phone with the fixture's exercises to one with `owned` and `catalog`.
    private func receive(_ routine: Routine, owned: [Routine], catalog: [Exercise]) -> ReceivedWorkouts {
        let sent = SharedRoutine(routine, on: [.monday], in: ExerciseCatalog([bench, sled]))
        let ids = SequentialIDs()
        return ReceivedWorkouts(
            SharedWorkouts(routines: [sent]),
            owned: owned,
            catalog: ExerciseCatalog(catalog),
            revision: revision,
            makeID: ids.make
        )
    }
}
