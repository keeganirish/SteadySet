import Domain
import Foundation
import Testing

struct WorkoutValidationTests {
    private let start = Date(timeIntervalSince1970: 1_797_000_000)

    @Test("A typical set is valid, including a zero-rep failed attempt", arguments: [0, 5, 1_000])
    func acceptsRealisticReps(reps: Int) throws {
        let set = try Fixture.set(reps: reps, kilograms: 100)

        #expect(throws: Never.self) { try set.validate() }
    }

    @Test("Impossible rep counts are rejected", arguments: [-1, 1_001])
    func rejectsImpossibleReps(reps: Int) throws {
        let set = try Fixture.set(reps: reps, kilograms: 100)

        #expect(throws: ValidationError(field: .reps)) { try set.validate() }
    }

    @Test("RPE must be on the 1–10 scale", arguments: [0.5, 10.5, .nan])
    func rejectsRPEOffScale(rpe: Double) throws {
        var set = try Fixture.set(reps: 5, kilograms: 100)
        set.rpe = rpe

        #expect(throws: ValidationError(field: .rpe)) { try set.validate() }
    }

    @Test("A set can't sit before the start of its workout")
    func rejectsNegativePosition() throws {
        var set = try Fixture.set(reps: 5, kilograms: 100)
        set.position = -1

        #expect(throws: ValidationError(field: .position)) { try set.validate() }
    }

    @Test("Notes are capped so one field can't bloat storage and sync")
    func rejectsOverlongNote() throws {
        var set = try Fixture.set(reps: 5, kilograms: 100)
        set.note = String(repeating: "a", count: 2_001)

        #expect(throws: ValidationError(field: .note)) { try set.validate() }
    }

    @Test("A workout can't end before it started")
    func rejectsWorkoutEndingBeforeStart() throws {
        let workout = Workout(
            id: Fixture.id(1),
            startedAt: start,
            endedAt: start.addingTimeInterval(-1),
            revision: try Fixture.timestamp()
        )

        #expect(throws: ValidationError(field: .endedAt)) { try workout.validate() }
    }

    @Test("A UTC offset no clock uses is rejected", arguments: [-43_201, 50_401])
    func rejectsImpossibleOffset(seconds: Int) throws {
        var workout = Workout(id: Fixture.id(1), startedAt: start, revision: try Fixture.timestamp())
        workout.utcOffsetSeconds = seconds
        let schedule = PastSchedule(
            weekdays: [],
            endedAt: start,
            utcOffsetSeconds: seconds,
            revision: try Fixture.timestamp()
        )

        #expect(throws: ValidationError(field: .utcOffset)) { try workout.validate() }
        #expect(throws: ValidationError(field: .utcOffset)) { try schedule.validate() }
    }

    @Test("A workout still in progress is valid")
    func acceptsOpenWorkout() throws {
        let workout = Workout(id: Fixture.id(1), startedAt: start, revision: try Fixture.timestamp())

        #expect(throws: Never.self) { try workout.validate() }
    }
}
