import Domain
import Foundation
import Testing

struct WeekPlacesTests {
    // 2026-12-24 00:00 UTC, a Thursday.
    private let thursday = Date(timeIntervalSince1970: 1_798_070_400)
    private let calendar: Calendar
    private let push: Routine
    private let hotelPush: Routine
    private let hotel: GymProfile

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        self.calendar = calendar
        push = try Fixture.routine(1)
        hotel = GymProfile(id: Fixture.id(9), name: "Hotel", equipment: [], revision: try Fixture.timestamp())
        var version = try Fixture.routine(2)
        version.versionOf = push.id
        version.gymProfileID = hotel.id
        hotelPush = version
    }

    private func week(
        everyWeek placeID: UUID? = nil,
        switchedTo switchedID: UUID? = nil,
        places: [GymProfile]? = nil
    ) throws -> WeekPlan {
        let revision = try Fixture.timestamp()
        let day = PlannedDay(weekday: .thursday, routineID: push.id, gymProfileID: placeID, revision: revision)
        let date = CalendarDay(containing: thursday, in: calendar)
        return WeekPlan(
            routines: [push, hotelPush],
            days: [day],
            switchedDays: [SwitchedDay(day: date, gymProfileID: switchedID, revision: revision)],
            places: places ?? [hotel]
        )
    }

    private func finished(_ routine: Routine) throws -> Workout {
        Workout(
            id: Fixture.workoutID,
            routineID: routine.id,
            startedAt: thursday,
            endedAt: thursday,
            revision: try Fixture.timestamp()
        )
    }

    @Test("A switched date uses the version for its place, and the next week goes back")
    func switchedDate() throws {
        let week = try week(switchedTo: hotel.id)
        let nextThursday = try #require(calendar.date(byAdding: .day, value: 7, to: thursday))

        #expect(week.routine(on: thursday, calendar: calendar)?.id == hotelPush.id)
        #expect(week.routine(on: nextThursday, calendar: calendar)?.id == push.id)
        #expect(week[.thursday]?.id == push.id && week.places == [hotel])
    }

    @Test("A weekday can be at another place every week, until that place is deleted")
    func everyWeek() throws {
        #expect(try week(everyWeek: hotel.id).routine(on: thursday, calendar: calendar)?.id == hotelPush.id)

        let deleted = try week(everyWeek: hotel.id, switchedTo: hotel.id, places: [])
        #expect(deleted.routine(on: thursday, calendar: calendar)?.id == push.id)
        #expect(deleted.placeID(on: thursday, calendar: calendar) == nil)
    }

    @Test("A version is not listed as a routine of its own")
    func versionsAreHidden() throws {
        let week = try week()

        #expect(week.routines.map(\.id) == [push.id])
        #expect(week.versions(of: push.id).map(\.id) == [hotelPush.id])
        #expect(week.version(of: push, at: hotel.id).id == hotelPush.id)
        #expect(week.version(of: push, at: nil).id == push.id)
    }

    @Test("Any version finishes the day, whichever place the day is at now")
    func anyVersionCounts() throws {
        let week = try week()
        let workout = try finished(hotelPush)
        let next = try #require(Routine.next(from: week, after: [workout], now: thursday, calendar: calendar))

        #expect(next.day == calendar.date(byAdding: .day, value: 7, to: thursday))
        #expect(week.lastTrained(in: [workout]) == [push.id: thursday])
    }
}
