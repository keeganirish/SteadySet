import Domain
import Foundation
import Testing

struct NextRoutineTests {
    private enum Byte {
        static let push: UInt8 = 20
        static let pull: UInt8 = 21
        static let legs: UInt8 = 22
        static let workout: UInt8 = 30
    }

    private enum Hours {
        static let one: TimeInterval = 3_600
    }

    private let start = Date(timeIntervalSince1970: Fixture.startSeconds)

    private func routine(_ byte: UInt8) throws -> Routine {
        Routine(id: Fixture.id(byte), name: "\(byte)", exercises: [], revision: try Fixture.timestamp())
    }

    private func workout(_ byte: UInt8, hoursIn: Double, finished: Bool = true) throws -> Workout {
        let ended = start.addingTimeInterval(hoursIn * Hours.one)
        return Workout(
            id: Fixture.id(Byte.workout + byte),
            routineID: Fixture.id(byte),
            startedAt: ended,
            endedAt: finished ? ended : nil,
            revision: try Fixture.timestamp()
        )
    }

    @Test("A routine never trained comes first, in display order")
    func untrainedFirst() throws {
        let routines = try [Byte.push, Byte.pull, Byte.legs].map(routine)
        let workouts = [try workout(Byte.push, hoursIn: 1)]

        #expect(Routine.next(from: routines, after: workouts)?.id == Fixture.id(Byte.pull))
    }

    @Test("Once all are trained, the one trained longest ago is next")
    func leastRecent() throws {
        let routines = try [Byte.push, Byte.pull, Byte.legs].map(routine)
        let workouts = try [
            workout(Byte.push, hoursIn: 1),
            workout(Byte.pull, hoursIn: 2),
            workout(Byte.legs, hoursIn: 3),
            workout(Byte.push, hoursIn: 4),
        ]

        #expect(Routine.next(from: routines, after: workouts)?.id == Fixture.id(Byte.pull))
    }

    @Test("An unfinished workout doesn't count as training a routine")
    func ignoresUnfinished() throws {
        let routines = try [Byte.push, Byte.pull].map(routine)
        let workouts = try [
            workout(Byte.push, hoursIn: 1, finished: false),
            workout(Byte.pull, hoursIn: 2),
        ]

        #expect(Routine.next(from: routines, after: workouts)?.id == Fixture.id(Byte.push))
    }

    @Test("No routines, no suggestion")
    func empty() {
        #expect(Routine.next(from: [], after: []) == nil)
    }
}
