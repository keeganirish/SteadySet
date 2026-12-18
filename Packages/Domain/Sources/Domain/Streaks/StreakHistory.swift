import Foundation

/// Everything a weekly-target streak depends on.
public struct StreakHistory: Sendable {
    /// Workouts per week the person is aiming for.
    public var weeklyTarget: Int
    /// When each finished workout ended. Several on one day count as one day.
    public var workouts: [Date]
    /// Planned rest days and vacation days. Each lowers its week's target by one.
    public var excusedDays: [Date]
    /// Any moment inside a week the person spent a streak freeze on.
    public var frozenWeeks: [Date]

    /// Creates a history; days and weeks are matched with the calendar passed to the streak.
    public init(weeklyTarget: Int, workouts: [Date], excusedDays: [Date] = [], frozenWeeks: [Date] = []) {
        self.weeklyTarget = weeklyTarget
        self.workouts = workouts
        self.excusedDays = excusedDays
        self.frozenWeeks = frozenWeeks
    }
}

/// Where the person stands this week and how many weeks in a row they've hit their target.
public struct StreakSummary: Equatable, Sendable {
    /// Consecutive weeks that met their target. Excused and frozen weeks pause the count.
    public let weeks: Int
    /// Distinct days with a workout so far this week.
    public let daysThisWeek: Int
    /// This week's target after excused days.
    public let targetThisWeek: Int

    /// Creates a summary; ``WeeklyStreak`` is the only producer outside previews and tests.
    public init(weeks: Int, daysThisWeek: Int, targetThisWeek: Int) {
        self.weeks = weeks
        self.daysThisWeek = daysThisWeek
        self.targetThisWeek = targetThisWeek
    }
}
