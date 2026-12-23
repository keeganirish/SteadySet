import Foundation
import Testing

@testable import Domain

/// Bytes a hostile sender could put behind a valid checksum.
struct SharedWorkoutsPackingTests {
    /// Version 1, one routine named "A" on Monday, with bench press for 3 sets of 8 to 12.
    private static let valid: [UInt8] = [1, 1, 1, 65, 2, 1, 1, 3, 8, 4, 0]

    @Test("The bytes the other tests alter are valid themselves")
    func validBytes() throws {
        let workouts = try SharedWorkouts(packed: Self.valid)

        #expect(workouts.routines.map(\.name) == ["A"])
        #expect(try workouts.packed() == Self.valid)
    }

    @Test(
        "One value outside what the app accepts rejects the whole link",
        arguments: [
            [1, 0],  // no routines
            [1, 21],  // more routines than allowed
            [1, 1, 1, 65, 2, 0],  // no exercises
            [1, 1, 1, 65, 2, 41],  // more exercises than allowed
            [1, 1, 0, 2, 1, 1, 3, 8, 4, 0],  // empty name
            [1, 1, 9, 65],  // name longer than the link
            [1, 1, 1, 0xFF, 2, 1, 1, 3, 8, 4, 0],  // name that isn't text
            [1, 1, 1, 65, 0x80, 1, 1, 1, 3, 8, 4, 0],  // an eighth weekday
            [1, 1, 1, 65, 2, 1, 1, 0, 8, 4, 0],  // no sets
            [1, 1, 1, 65, 2, 1, 1, 21, 8, 4, 0],  // too many sets
            [1, 1, 1, 65, 2, 1, 1, 3, 0, 4, 0],  // no reps
            [1, 1, 1, 65, 2, 1, 1, 3, 8, 93, 0],  // too many reps
            [1, 1, 1, 65, 2, 1, 1, 3, 8, 4, 0x92, 0x1C],  // rest over an hour
            [1, 1, 1, 65, 2, 1, 1, 3, 8, 4, 0xFF, 0xFF, 0xFF, 0x01],  // number longer than allowed
            [1, 2, 1, 65, 2, 1, 1, 3, 8, 4, 0, 1, 66, 2, 1, 1, 3, 8, 4, 0],  // two routines on Monday
            [1, 1, 1, 65, 2, 1, 1, 3, 8, 4, 0, 0],  // something after the end
        ] as [[UInt8]]
    )
    func hostileBytes(_ bytes: [UInt8]) {
        #expect(throws: WorkoutLinkError.unreadable) { try SharedWorkouts(packed: bytes) }
    }

    @Test("Bytes that stop early are refused at every length")
    func cutShort() {
        for length in Self.valid.indices {
            #expect(throws: WorkoutLinkError.unreadable) {
                try SharedWorkouts(packed: Array(Self.valid.prefix(length)))
            }
        }
    }

    @Test(
        "Formats, exercises and classifications from a later version ask for an update",
        arguments: [
            [2, 1],
            [1, 1, 1, 65, 2, 1, 0xFF, 0x7F, 3, 8, 4, 0],
            [1, 1, 1, 65, 2, 1, 0, 1, 66, 99, 0, 3, 8, 4, 0],
            [1, 1, 1, 65, 2, 1, 0, 1, 66, 0, 99, 3, 8, 4, 0],
        ] as [[UInt8]]
    )
    func laterVersions(_ bytes: [UInt8]) {
        #expect(throws: WorkoutLinkError.newerVersion) { try SharedWorkouts(packed: bytes) }
    }

    @Test("Every muscle group and equipment type can be sent")
    func coversEveryClassification() {
        #expect(Set(LinkFormat.muscleGroups) == Set(MuscleGroup.allCases))
        #expect(Set(LinkFormat.equipment) == Set(Equipment.allCases))
    }

    @Test("Workouts a receiver would refuse can't be sent")
    func unshareable() {
        let noExercises = SharedWorkouts(routines: [SharedRoutine(name: "Push", weekdays: [], exercises: [])])

        #expect(throws: WorkoutLinkError.notShareable) { try SharedWorkouts(routines: []).packed() }
        #expect(throws: WorkoutLinkError.notShareable) { try noExercises.packed() }
    }
}
