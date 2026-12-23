import Domain
import Foundation
import Testing

/// A person who trains Monday, Wednesday and Friday evenings in Los Angeles, then flies to Tokyo,
/// where each of those evenings is already the next day. Monday is 14 December 2026.
struct ZoneChangeTests {
    private static let evening = 18
    private let losAngeles = Calendar.gregorian(firstWeekday: 2, timeZone: "America/Los_Angeles")
    private let tokyo = Calendar.gregorian(firstWeekday: 2, timeZone: "Asia/Tokyo")

    private func routine(on weekdays: Set<Weekday>) throws -> Routine {
        Routine(
            id: Fixture.id(1),
            name: "Full Body",
            exercises: [],
            weekdays: weekdays,
            revision: try Fixture.timestamp()
        )
    }

    private func workout(from start: Date, to end: Date, in zone: Calendar) throws -> Workout {
        var workout = Workout(
            id: Fixture.workoutID,
            routineID: Fixture.id(1),
            startedAt: start,
            revision: try Fixture.timestamp()
        )
        workout.end(at: end, in: zone.timeZone)
        return workout
    }

    private func evenings(_ days: [Int]) throws -> [Workout] {
        try days.map { day in
            let time = try losAngeles.at(2026, 12, day, hour: Self.evening)
            return try workout(from: time, to: time, in: losAngeles)
        }
    }

    private func streak(
        _ workouts: [Workout],
        on weekdays: Set<Weekday>,
        pastSchedules: [PastSchedule] = [],
        calendar: Calendar
    ) throws -> DailyStreak {
        DailyStreak(
            routines: [try routine(on: weekdays)],
            pastSchedules: pastSchedules,
            workouts: workouts,
            active: nil,
            calendar: calendar
        )
    }

    @Test("Flying east keeps each workout on the day it was done, and the streak with it")
    func keepsStreakAfterFlight() throws {
        let days = [14, 16, 18]
        let streak = try streak(try evenings(days), on: [.monday, .wednesday, .friday], calendar: tokyo)
        let saturday = try tokyo.at(2026, 12, 19)

        for day in days {
            #expect(streak.status(of: try tokyo.at(2026, 12, day), now: saturday) == .trained)
        }
        // Monday to Friday, and Saturday's rest day.
        #expect(streak.count(now: saturday) == 6)
    }

    @Test("Flying west keeps a morning workout on the day it was done")
    func keepsMorningAfterFlightWest() throws {
        let morning = try tokyo.at(2026, 12, 14, hour: 8)
        let done = try workout(from: morning, to: morning, in: tokyo)

        let streak = try streak([done], on: [.monday], calendar: losAngeles)

        let monday = try losAngeles.at(2026, 12, 14)
        #expect(streak.status(of: monday, now: monday) == .trained)
        #expect(streak.status(of: try losAngeles.at(2026, 12, 13), now: monday) == .rest)
    }

    @Test("The grace hour is judged by the clock where the workout was done")
    func graceHourAfterFlight() throws {
        let start = try losAngeles.at(2026, 12, 14, hour: 23)
        let onTime = try losAngeles.at(2026, 12, 15, hour: 1)
        let monday = try tokyo.at(2026, 12, 14)

        let kept = try streak([try workout(from: start, to: onTime, in: losAngeles)], on: [], calendar: tokyo)
        let late = try workout(from: start, to: onTime.addingTimeInterval(1), in: losAngeles)
        let moved = try streak([late], on: [], calendar: tokyo)

        #expect(kept.status(of: monday, now: monday) == .trained)
        #expect(moved.status(of: monday, now: monday) == .due)
    }

    @Test("A changed plan starts on the day it was changed, wherever the phone is now")
    func planChangeAfterFlight() throws {
        let changed = try losAngeles.at(2026, 12, 16, hour: Self.evening)
        let before = PastSchedule(
            weekdays: [.monday, .wednesday],
            endedAt: changed,
            utcOffsetSeconds: losAngeles.timeZone.secondsFromGMT(for: changed),
            revision: try Fixture.timestamp()
        )
        let streak = try streak(try evenings([14]), on: [.monday], pastSchedules: [before], calendar: tokyo)

        // Wednesday belongs to the new plan, which rests that day.
        let thursday = try tokyo.at(2026, 12, 17)
        #expect(streak.status(of: try tokyo.at(2026, 12, 16), now: thursday) == .rest)
        #expect(streak.count(now: thursday) == 4)
    }

    @Test("A workout done before the flight isn't offered as missed after it")
    func missedAfterFlight() throws {
        let mornings = try [11, 14].map { day in
            let time = try tokyo.at(2026, 12, day, hour: 8)
            return try workout(from: time, to: time, in: tokyo)
        }

        let missed = Routine.missed(
            from: ([try routine(on: [.monday])], []),
            after: mornings,
            now: try losAngeles.at(2026, 12, 15),
            calendar: losAngeles
        )

        #expect(missed == nil)
    }

    @Test("A workout without a recorded offset is dated by the phone's zone")
    func withoutOffset() throws {
        var done = try #require(try evenings([14]).first)
        done.utcOffsetSeconds = nil

        let streak = try streak([done], on: [], calendar: tokyo)

        let tuesday = try tokyo.at(2026, 12, 15)
        #expect(streak.status(of: tuesday, now: tuesday) == .trained)
    }
}
