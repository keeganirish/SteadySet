import Domain
import Foundation
import Testing

/// Wednesday 16 December 2026 is a workout day; workouts here start late that evening.
struct GraceHourTests {
    private static let evening = 23
    private static let half = 30
    private let calendar = Calendar.gregorian(firstWeekday: 2)

    private func routine(on weekdays: Set<Weekday>) throws -> Routine {
        Routine(
            id: Fixture.id(1),
            name: "Full Body",
            exercises: [],
            weekdays: weekdays,
            revision: try Fixture.timestamp()
        )
    }

    private func workout(from start: Date, to end: Date?) throws -> Workout {
        Workout(
            id: Fixture.workoutID,
            routineID: Fixture.id(1),
            startedAt: start,
            endedAt: end,
            revision: try Fixture.timestamp()
        )
    }

    /// A daily plan with `last` and a workout two days before it, so the day between can be missed.
    private func streak(_ last: Workout, calendar: Calendar) throws -> DailyStreak {
        let everyDay = try routine(on: Set(Weekday.allCases))
        let earlier = try #require(calendar.date(byAdding: .day, value: -2, to: last.startedAt))
        return DailyStreak(
            routines: [everyDay],
            pastSchedules: [],
            workouts: [try workout(from: earlier, to: earlier), last],
            active: nil,
            calendar: calendar
        )
    }

    @Test("Finished by 1:00 AM counts for the day it started; later counts for the day it finished")
    func finishTimes() throws {
        let start = try calendar.at(2026, 12, 16, hour: Self.evening, minute: Self.half)
        let thursday = try calendar.at(2026, 12, 17)
        let onTime = [try calendar.at(2026, 12, 17, hour: 0, minute: 59), try calendar.at(2026, 12, 17, hour: 1)]
        let late = try calendar.at(2026, 12, 17, hour: 1).addingTimeInterval(1)

        for end in onTime {
            let streak = try streak(try workout(from: start, to: end), calendar: calendar)
            #expect(streak.status(of: start, now: thursday) == .trained)
            #expect(streak.status(of: thursday, now: thursday) == .due)
        }
        let missed = try streak(try workout(from: start, to: late), calendar: calendar)
        #expect(missed.status(of: start, now: thursday) == .missed)
        #expect(missed.status(of: thursday, now: thursday) == .trained)
    }

    @Test("A workout started exactly at midnight counts for the new day")
    func startAtMidnight() throws {
        let midnight = try calendar.at(2026, 12, 17, hour: 0)
        let done = try workout(from: midnight, to: try calendar.at(2026, 12, 17, hour: 0, minute: Self.half))

        let streak = try streak(done, calendar: calendar)

        #expect(streak.status(of: try calendar.at(2026, 12, 16), now: midnight) == .missed)
        #expect(streak.status(of: midnight, now: midnight) == .trained)
    }

    @Test("A workout still in progress after midnight holds the streak until 1:00 AM")
    func openAcrossMidnight() throws {
        let monday = try calendar.at(2026, 12, 14)
        let active = try workout(
            from: try calendar.at(2026, 12, 16, hour: Self.evening, minute: Self.half),
            to: nil
        )
        let streak = DailyStreak(
            routines: [try routine(on: [.monday, .wednesday])],
            pastSchedules: [],
            workouts: [try workout(from: monday, to: monday)],
            active: active,
            calendar: calendar
        )

        // Monday, Tuesday and Thursday's rest day count; Wednesday is open, then missed.
        #expect(streak.count(now: try calendar.at(2026, 12, 17, hour: 0, minute: 59)) == 3)
        #expect(streak.count(now: try calendar.at(2026, 12, 17, hour: 1)) == 1)
    }

    @Test("The grace hour ends at 1:00 AM on the nights the clocks change")
    func clockChanges() throws {
        let newYork = Calendar.gregorian(firstWeekday: 1, timeZone: "America/New_York")
        let london = Calendar.gregorian(firstWeekday: 2, timeZone: "Europe/London")
        let hour: TimeInterval = 3_600
        // London's spring change skips 1:00 AM, so the grace ends an hour after midnight there too.
        let nights = [(newYork, 3, 13), (newYork, 10, 31), (london, 3, 27), (london, 10, 30)]

        for (calendar, month, day) in nights {
            let start = try calendar.at(2027, month, day, hour: Self.evening)
            let nextNoon = try #require(calendar.date(byAdding: .day, value: 1, to: calendar.at(2027, month, day)))
            let graceEnd = calendar.startOfDay(for: nextNoon).addingTimeInterval(hour)

            let kept = try streak(try workout(from: start, to: graceEnd), calendar: calendar)
            let late = try streak(try workout(from: start, to: graceEnd.addingTimeInterval(1)), calendar: calendar)

            #expect(kept.status(of: start, now: nextNoon) == .trained)
            #expect(late.status(of: start, now: nextNoon) == .missed)
        }
    }

    @Test("A late workout keeps its routine from being offered as missed, and today's stays due")
    func missedAndNext() throws {
        let start = try calendar.at(2026, 12, 16, hour: Self.evening, minute: Self.half)
        let earlier = try calendar.at(2026, 12, 9)
        let thursday = try calendar.at(2026, 12, 17)
        let workouts = [
            try workout(from: earlier, to: earlier),
            try workout(from: start, to: try calendar.at(2026, 12, 17, hour: 0, minute: Self.half)),
        ]

        let wednesdayOnly = [try routine(on: [.wednesday])]
        #expect(Routine.missed(from: (wednesdayOnly, []), after: workouts, now: thursday, calendar: calendar) == nil)
        let both = [try routine(on: [.wednesday, .thursday])]
        let next = Routine.next(from: both, after: workouts, now: thursday, calendar: calendar)
        #expect(next?.day == calendar.startOfDay(for: thursday))
    }
}
