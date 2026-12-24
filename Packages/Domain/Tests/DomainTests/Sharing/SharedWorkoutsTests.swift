import Domain
import Foundation
import Testing

struct SharedWorkoutsTests {
    @Test("Names lose characters that hide or reorder text, and keep emoji and accents")
    func invisibleCharacters() {
        let routine = SharedRoutine(name: " Push\u{202E}\n\u{0007} Día 👩‍🚀 ", weekdays: [], exercises: [])

        #expect(routine.name == "Push Día 👩‍🚀")
    }

    @Test("Shared targets and names have the same limits as typed ones")
    func limits() {
        let nameless = CustomMovement(name: " ", muscleGroup: .back, equipment: .cable)

        #expect(throws: ValidationError(field: .name)) { try workouts(name: "", days: [[]]).validate() }
        #expect(throws: ValidationError(field: .name)) { try workouts(.custom(nameless), days: [[]]).validate() }
        #expect(throws: ValidationError(field: .targetSets)) { try workouts(sets: 21, days: [[]]).validate() }
        #expect(throws: ValidationError(field: .rest)) { try workouts(rest: .seconds(3_601), days: [[]]).validate() }
    }

    @Test("A day holds one routine, and one routine can cover several days")
    func oneRoutinePerDay() throws {
        try workouts(days: [[.monday, .friday], [.tuesday], []]).validate()

        #expect(throws: ValidationError(field: .weekdays)) {
            try workouts(days: [[.monday, .friday], [.friday]]).validate()
        }
    }

    /// One routine for each element of `days`, all alike.
    private func workouts(
        name: String = "Push",
        _ movement: SharedMovement = .builtIn(Fixture.exerciseID),
        sets: Int = 3,
        rest: Duration? = nil,
        days: [Set<Weekday>]
    ) -> SharedWorkouts {
        let exercise = SharedExercise(movement: movement, targetSets: sets, repRange: 8...12, rest: rest)
        return SharedWorkouts(
            routines: days.map { SharedRoutine(name: name, weekdays: $0, exercises: [exercise]) }
        )
    }
}
