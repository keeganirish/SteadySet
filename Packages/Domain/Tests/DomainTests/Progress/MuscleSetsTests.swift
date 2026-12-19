import Domain
import Foundation
import Testing

struct MuscleSetsTests {
    private let done = Date(timeIntervalSince1970: Fixture.startSeconds)
    private let bench = Fixture.id(10)
    private let row = Fixture.id(11)
    private let squat = Fixture.id(12)

    private func set(_ id: UInt8, of exercise: UUID, kind: SetKind = .working, done: Bool = true) throws -> WorkoutSet {
        let completedAt = done ? self.done : nil
        var set = try Fixture.set(reps: 5, kilograms: 60, kind: kind, id: Fixture.id(id), completedAt: completedAt)
        set.exerciseID = exercise
        return set
    }

    @Test("Checked-off working sets count per muscle group, most first, ties in group order")
    func tallies() throws {
        let sets = [
            try set(1, of: squat), try set(2, of: squat), try set(3, of: squat),
            try set(4, of: row), try set(5, of: bench),
            try set(6, of: bench, kind: .warmUp), try set(7, of: row, done: false),
        ]

        let tally = MuscleSets.tally(sets, muscles: [bench: .chest, row: .back, squat: .quadriceps])

        #expect(tally.map(\.muscle) == [.quadriceps, .chest, .back])
        #expect(tally.map(\.sets) == [3, 1, 1])
    }

    @Test("Deleted sets and exercises with no known muscle group are left out")
    func skipsUnknown() throws {
        var deleted = try set(1, of: bench)
        deleted.deletedAt = done
        let unknown = try set(2, of: Fixture.id(99))

        #expect(MuscleSets.tally([deleted, unknown], muscles: [bench: .chest]).isEmpty)
    }
}
