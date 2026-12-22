import Foundation

/// What one day of the person's weekly plan came to.
public enum PlanDay: Equatable, Sendable {
    /// A workout was finished that day, scheduled or not.
    case trained
    /// Not a workout day, and nothing was done; it still counts toward the streak. Also any past
    /// day before the first workout.
    case rest
    /// A past workout day with no workout, after the first one ever finished; it ends the streak.
    case missed
    /// Today is a workout day and the workout isn't done yet, or yesterday's is still in progress
    /// shortly after midnight.
    case due
    /// A workout day still to come.
    case planned
}

/// Counts a streak in days: every scheduled workout day that was done and every rest day.
/// A missed workout day ends it, and today never does, because it isn't over yet.
///
/// Each past day is judged by the schedule in effect then, so changing workout days can't undo an
/// earned streak. With no schedule at all every day is a workout day, which makes this a plain
/// daily streak.
public struct DailyStreak: Sendable {
    private let calendar: Calendar
    private let currentDays: Set<Weekday>
    private let pastSchedules: [PastSchedule]
    private let trainedDays: Set<Date>
    private let firstWorkout: Date?
    private let active: Workout?

    /// A streak for the weekly plan made of `routines`, its `pastSchedules` and the finished
    /// `workouts`. `active` is the workout in progress, which keeps its day open past midnight
    /// while it can still count.
    public init(
        routines: [Routine],
        pastSchedules: [PastSchedule],
        workouts: [Workout],
        active: Workout?,
        calendar: Calendar
    ) {
        self.calendar = calendar
        self.pastSchedules = pastSchedules
        currentDays = routines.reduce(into: []) { $0.formUnion($1.weekdays) }
        trainedDays = Set(workouts.compactMap { $0.planDay(in: calendar) })
        firstWorkout = trainedDays.min()
        self.active = active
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
        let start = calendar.startOfDay(for: day)
        if trainedDays.contains(start) { return .trained }
        let workoutDays = pastSchedules.weekdays(on: start, calendar: calendar) ?? currentDays
        let isWorkoutDay =
            workoutDays.isEmpty
            || Weekday(rawValue: calendar.component(.weekday, from: day)).map(workoutDays.contains) == true
        guard isWorkoutDay else { return .rest }
        let today = calendar.startOfDay(for: now)
        if start == today || isHeldOpen(start, now: now) { return .due }
        if start > today { return .planned }
        // Nothing can be missed before the first workout, such as the days before installing.
        return firstWorkout.map { start > $0 } == true ? .missed : .rest
    }

    private func isHeldOpen(_ day: Date, now: Date) -> Bool {
        guard let active, calendar.startOfDay(for: active.startedAt) == day else { return false }
        return calendar.endOfGrace(after: day).map { now < $0 } ?? false
    }
}
