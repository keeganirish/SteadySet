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

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func next(_ routines: [Routine], _ workouts: [Workout], hoursIn: Double = 0) -> NextRoutine? {
        Routine.next(
            from: routines,
            after: workouts,
            now: start.addingTimeInterval(hoursIn * Hours.one),
            calendar: calendar
        )
    }

    private func scheduled(_ byte: UInt8, on weekdays: Set<Weekday>) throws -> Routine {
        var routine = try routine(byte)
        routine.weekdays = weekdays
        return routine
    }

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

        #expect(next(routines, workouts)?.routine.id == Fixture.id(Byte.pull))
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

        #expect(next(routines, workouts)?.routine.id == Fixture.id(Byte.pull))
    }

    @Test("An unfinished workout doesn't count as training a routine")
    func ignoresUnfinished() throws {
        let routines = try [Byte.push, Byte.pull].map(routine)
        let workouts = try [
            workout(Byte.push, hoursIn: 1, finished: false),
            workout(Byte.pull, hoursIn: 2),
        ]

        #expect(next(routines, workouts)?.routine.id == Fixture.id(Byte.push))
    }

    @Test("No routines, no suggestion")
    func empty() {
        #expect(next([], []) == nil)
    }

    @Test("A routine scheduled today comes first and is dated today")
    func scheduledToday() throws {
        let today = try #require(startWeekday)
        let routines = try [routine(Byte.push), scheduled(Byte.pull, on: [today])]

        let suggestion = next(routines, [])

        #expect(suggestion?.routine.id == Fixture.id(Byte.pull))
        #expect(suggestion?.day == calendar.startOfDay(for: start))
    }

    @Test("Once today's routine is done, the next scheduled day is suggested")
    func doneTodayMovesOn() throws {
        let today = try #require(startWeekday)
        let later = try #require(Weekday(rawValue: (today.rawValue + 1) % Weekday.allCases.count + 1))
        let routines = try [scheduled(Byte.push, on: [today]), scheduled(Byte.legs, on: [later])]

        let suggestion = next(routines, [try workout(Byte.push, hoursIn: 1)], hoursIn: 2)

        let expectedDay = calendar.date(byAdding: .day, value: 2, to: calendar.startOfDay(for: start))
        #expect(suggestion?.routine.id == Fixture.id(Byte.legs))
        #expect(suggestion?.day == expectedDay)
    }

    @Test("A routine only scheduled today comes round again next week once done")
    func weeklyRepeat() throws {
        let today = try #require(startWeekday)
        let routines = [try scheduled(Byte.push, on: [today])]

        let suggestion = next(routines, [try workout(Byte.push, hoursIn: 1)], hoursIn: 2)

        let nextWeek = calendar.date(byAdding: .day, value: 7, to: calendar.startOfDay(for: start))
        #expect(suggestion?.day == nextWeek)
    }

    @Test("Unscheduled routines are ignored once any routine has a schedule")
    func scheduleWins() throws {
        let today = try #require(startWeekday)
        let tomorrow = try #require(Weekday(rawValue: today.rawValue % Weekday.allCases.count + 1))
        let routines = try [routine(Byte.push), scheduled(Byte.legs, on: [tomorrow])]

        #expect(next(routines, [])?.routine.id == Fixture.id(Byte.legs))
    }

    private var startWeekday: Weekday? {
        Weekday(rawValue: calendar.component(.weekday, from: start))
    }
}
