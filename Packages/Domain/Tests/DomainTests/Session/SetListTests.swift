import Domain
import Foundation
import Testing

struct SetListTests {
    private var fixture = SessionFixture()

    @Test("Sets group by exercise in the order each was first logged")
    mutating func groupsByExercise() throws {
        let list = SetList([
            try fixture.set(SessionFixture.row, position: 2),
            try fixture.set(SessionFixture.bench, position: 0),
            try fixture.set(SessionFixture.bench, position: 1),
        ])

        #expect(list.exercises.map(\.exerciseID) == [SessionFixture.bench, SessionFixture.row])
        #expect(list.exercises.map(\.sets.count) == [2, 1])
    }

    @Test("Repeating a set copies its values, unchecked, straight after it and shifts later sets")
    mutating func repeatsLastSet() throws {
        var list = SetList([
            try fixture.set(SessionFixture.bench, position: 0, reps: 7, pounds: 185),
            try fixture.set(SessionFixture.row, position: 1),
        ])
        let id = fixture.makeID()
        let revision = try SessionFixture.later()

        let changed = list.repeatLastSet(of: SessionFixture.bench, id: id, revision: revision)

        let copy = try #require(list.sets.first { $0.id == id })
        #expect(list.sets.map(\.exerciseID) == [SessionFixture.bench, SessionFixture.bench, SessionFixture.row])
        #expect(copy.reps == 7 && copy.weight == list.sets[0].weight && copy.completedAt == nil)
        #expect(Set(changed.map(\.id)) == [id, list.sets[2].id])
        #expect(changed.allSatisfy { $0.revision == revision })
    }

    @Test("Repeating an exercise with no sets changes nothing")
    mutating func repeatWithoutSets() throws {
        var list = SetList([try fixture.set(SessionFixture.bench, position: 0)])

        let changed = list.repeatLastSet(
            of: SessionFixture.row,
            id: fixture.makeID(),
            revision: try SessionFixture.later()
        )

        #expect(changed.isEmpty)
        #expect(list.sets.count == 1)
    }

    @Test("A new exercise's first set goes at the end")
    mutating func insertsNewExerciseLast() throws {
        var list = SetList([try fixture.set(SessionFixture.bench, position: 0)])
        let added = try fixture.set(SessionFixture.row, position: 0, isCompleted: false)

        let changed = list.insert(added, revision: try SessionFixture.later())

        #expect(list.sets.last?.id == added.id)
        #expect(changed.map(\.position) == [1])
    }

    @Test("Warm-ups go before their exercise's first set, and later sets shift down")
    mutating func insertsWarmUpsFirst() throws {
        let row = try fixture.set(SessionFixture.row, position: 0)
        let bench = try fixture.set(SessionFixture.bench, position: 1)
        var list = SetList([row, bench])
        let warmUps = [
            try fixture.set(SessionFixture.bench, position: 0, isCompleted: false),
            try fixture.set(SessionFixture.bench, position: 0, isCompleted: false),
        ]

        let changed = list.insertFirst(warmUps, revision: try SessionFixture.later())

        #expect(list.sets.map(\.id) == [row.id] + warmUps.map(\.id) + [bench.id])
        #expect(list.sets.map(\.position) == [0, 1, 2, 3])
        #expect(Set(changed.map(\.id)) == Set(warmUps.map(\.id) + [bench.id]))
        #expect(list.insertFirst([], revision: try SessionFixture.later()).isEmpty)
    }

    @Test("Moving an exercise carries all its sets and renumbers every set that shifted")
    mutating func movesExercise() throws {
        var list = SetList([
            try fixture.set(SessionFixture.bench, position: 0),
            try fixture.set(SessionFixture.bench, position: 1),
            try fixture.set(SessionFixture.row, position: 2),
        ])
        let revision = try SessionFixture.later()

        let changed = list.moveExercises(from: [1], to: 0, revision: revision)

        #expect(list.exercises.map(\.exerciseID) == [SessionFixture.row, SessionFixture.bench])
        #expect(list.sets.map(\.position) == [0, 1, 2])
        #expect(changed.count == 3 && changed.allSatisfy { $0.revision == revision })
    }

    @Test("Removing a set soft-deletes it and closes the gap")
    mutating func removesSet() throws {
        let first = try fixture.set(SessionFixture.bench, position: 0)
        let second = try fixture.set(SessionFixture.bench, position: 1)
        var list = SetList([first, second])

        let changed = list.remove(first.id, at: SessionFixture.start, revision: try SessionFixture.later())

        #expect(list.sets.map(\.id) == [second.id])
        #expect(changed.first?.deletedAt == SessionFixture.start)
        #expect(changed.last?.position == 0)
    }

    @Test("Removing an unknown set changes nothing")
    mutating func removeUnknown() throws {
        var list = SetList([try fixture.set(SessionFixture.bench, position: 0)])

        #expect(list.remove(Fixture.id(99), at: SessionFixture.start, revision: try SessionFixture.later()).isEmpty)
    }

    @Test("Replacing a set keeps its place and drops deleted sets on load")
    mutating func replacesInPlace() throws {
        var deleted = try fixture.set(SessionFixture.row, position: 1)
        deleted.deletedAt = SessionFixture.start
        var list = SetList([try fixture.set(SessionFixture.bench, position: 0), deleted])
        var edited = list.sets[0]
        edited.reps = 3

        list.replace(edited)

        #expect(list.sets == [edited])
    }
}
