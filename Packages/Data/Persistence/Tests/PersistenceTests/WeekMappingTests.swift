import Domain
import Foundation
import Testing

@testable import Persistence

struct WeekMappingTests {
    private func revision() throws -> HybridTimestamp {
        try #require(HybridTimestamp(encoded: StoreFixture.revision))
    }

    @Test("A planned day and a rest day survive a round trip", arguments: [StoreFixture.id(10), nil])
    func plannedDayRoundTrips(routineID: UUID?) throws {
        let day = PlannedDay(
            weekday: .thursday,
            routineID: routineID,
            gymProfileID: routineID,
            revision: try revision()
        )

        #expect(try PlannedDayEntity(day).domainValue() == day)
    }

    @Test("A switched day survives a round trip")
    func switchedDayRoundTrips() throws {
        let switched = SwitchedDay(
            day: try #require(CalendarDay(encoded: "2026-12-23")),
            gymProfileID: StoreFixture.id(30),
            revision: try revision()
        )

        #expect(try SwitchedDayEntity(switched).domainValue() == switched)
    }

    @Test("A day that can't be read is reported instead of guessed")
    func unreadableDays() {
        let planned = PlannedDayEntity(weekday: 8, revision: StoreFixture.revision)
        let switched = SwitchedDayEntity(day: "tomorrow", revision: StoreFixture.revision)

        #expect(throws: PersistenceError.storeFailed) { try planned.domainValue() }
        #expect(throws: PersistenceError.storeFailed) { try switched.domainValue() }
    }

    @Test("A routine keeps its category, place and the routine it is a version of")
    func routineVersionRoundTrips() throws {
        let routine = Routine(
            id: StoreFixture.id(10),
            name: "Push",
            exercises: [],
            category: .push,
            gymProfileID: StoreFixture.id(30),
            versionOf: StoreFixture.id(11),
            revision: try revision()
        )

        #expect(try RoutineEntity(routine).domainValue() == routine)
    }
}
