import Domain
import Foundation
import Testing

/// Builds sets for one workout with IDs from a counter, so tests read as data.
struct SessionFixture {
    private enum Byte {
        static let bench: UInt8 = 10
        static let row: UInt8 = 11
    }

    static let bench = Fixture.id(Byte.bench)
    static let row = Fixture.id(Byte.row)
    static let start = Date(timeIntervalSince1970: Fixture.startSeconds)

    private(set) var nextID: UInt8 = 100

    mutating func makeID() -> UUID {
        nextID += 1
        return Fixture.id(nextID)
    }

    mutating func set(
        _ exerciseID: UUID,
        position: Int,
        reps: Int = 5,
        pounds: Double = 135,
        workoutID: UUID = Fixture.workoutID,
        isCompleted: Bool = true
    ) throws -> WorkoutSet {
        WorkoutSet(
            id: makeID(),
            workoutID: workoutID,
            exerciseID: exerciseID,
            position: position,
            reps: reps,
            weight: try #require(Weight(pounds, .pounds)),
            completedAt: isCompleted ? Self.start : nil,
            revision: try Fixture.timestamp()
        )
    }

    static func workout(_ id: UUID, endedAt: Date? = start) throws -> Workout {
        Workout(id: id, startedAt: start, endedAt: endedAt, revision: try Fixture.timestamp())
    }

    static func later() throws -> HybridTimestamp {
        var clock = HybridLogicalClock(resuming: try Fixture.timestamp())
        return clock.tick(now: start)
    }
}
