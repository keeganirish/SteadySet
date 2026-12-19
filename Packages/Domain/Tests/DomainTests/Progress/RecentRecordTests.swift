import Domain
import Foundation
import Testing

struct RecentRecordTests {
    private static func at(_ seconds: TimeInterval) -> Date {
        Date(timeIntervalSince1970: Fixture.startSeconds + seconds)
    }

    @Test("A heavier weight outranks extra reps made in the same workout")
    func heaviestWins() throws {
        let history = [try Fixture.set(reps: 5, kilograms: 100, id: Fixture.id(10), completedAt: Self.at(0))]
        let moreReps = try Fixture.set(reps: 8, kilograms: 100, id: Fixture.id(11), completedAt: Self.at(100))
        let heavier = try Fixture.set(reps: 3, kilograms: 105, id: Fixture.id(12), completedAt: Self.at(200))
        let workout = [moreReps, heavier]

        let recent = try #require(RecentRecord(in: workout, history: history + workout))

        #expect(recent.set == heavier)
        #expect(recent.record == .heaviestWeight)
    }

    @Test("Only sets completed earlier count, so a repeated weight is a record once")
    func comparesWithEarlierSets() throws {
        let history = [try Fixture.set(reps: 5, kilograms: 100, id: Fixture.id(10), completedAt: Self.at(0))]
        let first = try Fixture.set(reps: 3, kilograms: 110, id: Fixture.id(11), completedAt: Self.at(100))
        let second = try Fixture.set(reps: 3, kilograms: 110, id: Fixture.id(12), completedAt: Self.at(200))

        let recent = try #require(RecentRecord(in: [first, second], history: history + [first, second]))

        #expect(recent.set == first)
    }

    @Test("A workout without a record, or an exercise's first session, has none")
    func noRecord() throws {
        let history = [try Fixture.set(reps: 5, kilograms: 100, id: Fixture.id(10), completedAt: Self.at(0))]
        let lighter = try Fixture.set(reps: 5, kilograms: 90, id: Fixture.id(11), completedAt: Self.at(100))

        #expect(RecentRecord(in: [lighter], history: history + [lighter]) == nil)
        #expect(RecentRecord(in: history, history: history) == nil)
    }
}
