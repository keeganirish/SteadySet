import Foundation

/// One week on the dashboard calendar: its days and whether it met the target.
public struct StreakWeek: Equatable, Sendable {
    /// How a week counts towards the streak.
    public enum Outcome: Equatable, Sendable {
        /// Hit the target.
        case met
        /// Ended short of the target, breaking the streak.
        case missed
        /// Excused or frozen, so it neither adds to nor breaks the streak.
        case paused
        /// The current week, not yet met; it can still be.
        case inProgress
    }

    /// One day of the week.
    public struct Day: Equatable, Sendable {
        /// The start of the day.
        public let date: Date
        /// Whether a workout finished that day.
        public let trained: Bool
        /// Whether the day is after today, so the calendar can leave it blank.
        public let isFuture: Bool
    }

    /// The days in calendar order, starting on the person's first weekday.
    public let days: [Day]
    /// How the week counts.
    public let outcome: Outcome
}

extension WeeklyStreak {
    /// The `count` weeks up to and including the one containing `now`, oldest first.
    public func weeks(of history: StreakHistory, now: Date, count: Int) -> [StreakWeek] {
        let index = WeekIndex(history, calendar: calendar)
        let today = calendar.startOfDay(for: now)
        return (0..<count).reversed().compactMap { weeksAgo in
            guard
                let date = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: now),
                let interval = calendar.dateInterval(of: .weekOfYear, for: date)
            else { return nil }
            let week = calendar.week(containing: date)
            let days = daysStarting(interval.start).map { day in
                StreakWeek.Day(
                    date: day,
                    trained: index.trained(on: calendar.day(containing: day), in: week),
                    isFuture: day > today
                )
            }
            return StreakWeek(days: days, outcome: outcome(of: week, in: index, isCurrent: weeksAgo == 0))
        }
    }

    private func daysStarting(_ start: Date) -> [Date] {
        let daysPerWeek = calendar.range(of: .weekday, in: .weekOfYear, for: start)?.count ?? 0
        return (0..<daysPerWeek).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private func outcome(of week: DateComponents, in index: WeekIndex, isCurrent: Bool) -> StreakWeek.Outcome {
        switch index.outcome(of: week) {
        case .met: .met
        case .paused: .paused
        case .missed: isCurrent ? .inProgress : .missed
        }
    }
}
