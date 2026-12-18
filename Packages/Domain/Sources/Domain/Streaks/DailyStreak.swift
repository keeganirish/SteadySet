import Foundation

/// What one day of the person's weekly plan came to.
public enum PlanDay: Equatable, Sendable {
    /// A workout was finished that day, scheduled or not.
    case trained
    /// Not a workout day, and nothing was done; it still counts toward the streak.
    case rest
    /// A past workout day with no workout; it ends the streak.
    case missed
    /// Today is a workout day and the workout isn't done yet.
    case due
    /// A workout day still to come.
    case planned
}

/// Counts a streak in days: every scheduled workout day that was done and every rest day.
/// A missed workout day ends it, and today never does, because it isn't over yet.
///
/// Past days are judged by the current schedule, since earlier schedules aren't kept. With no
/// schedule at all every day is a workout day, which makes this a plain daily streak.
public struct DailyStreak: Sendable {
    private let calendar: Calendar
    private let workoutDays: Set<Weekday>
    private let trainedDays: Set<DateComponents>
    private let firstWorkout: Date?

    /// A streak for the weekly plan made of `routines` and the finished `workouts`.
    public init(routines: [Routine], workouts: [Workout], calendar: Calendar) {
        self.calendar = calendar
        workoutDays = routines.reduce(into: []) { $0.formUnion($1.weekdays) }
        let finished = workouts.compactMap(\.endedAt)
        trainedDays = Set(finished.map(calendar.day(containing:)))
        firstWorkout = finished.min().map(calendar.startOfDay(for:))
    }

    /// Days in a row as of `now`, counted back to the first workout ever finished.
    public func count(now: Date) -> Int {
        guard let firstWorkout else { return 0 }
        var count = 0
        var day = calendar.startOfDay(for: now)
        while day >= firstWorkout {
            switch status(of: day, now: now) {
            case .trained, .rest: count += 1
            case .missed: return count
            case .due, .planned: break
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// Each day of the week containing `now`, in the order the person's calendar starts its week.
    public func week(containing now: Date) -> [(day: Date, status: PlanDay)] {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: now) else { return [] }
        return (0..<Weekday.allCases.count).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: week.start).map { ($0, status(of: $0, now: now)) }
        }
    }

    /// The status of the day containing `day`.
    public func status(of day: Date, now: Date) -> PlanDay {
        if trainedDays.contains(calendar.day(containing: day)) { return .trained }
        let isWorkoutDay =
            workoutDays.isEmpty
            || Weekday(rawValue: calendar.component(.weekday, from: day)).map(workoutDays.contains) == true
        guard isWorkoutDay else { return .rest }
        let today = calendar.startOfDay(for: now)
        let start = calendar.startOfDay(for: day)
        if start == today { return .due }
        return start < today ? .missed : .planned
    }
}

extension Calendar {
    func day(containing date: Date) -> DateComponents {
        dateComponents([.year, .month, .day], from: date)
    }
}
