import Foundation

/// Counts a streak in weeks rather than days, so rest days are part of the plan instead of a
/// reason to lose it.
///
/// Weeks come from the injected calendar, so they start on the person's `firstWeekday`, follow
/// their time zone and survive DST and year boundaries without any fixed-length arithmetic.
public struct WeeklyStreak: Sendable {
    let calendar: Calendar

    /// Uses `calendar` for every day and week boundary.
    public init(calendar: Calendar) {
        self.calendar = calendar
    }

    /// The streak as of `now`. The current week counts once it's met but never breaks the streak,
    /// because it isn't over yet.
    public func summary(of history: StreakHistory, now: Date) -> StreakSummary {
        let weeks = WeekIndex(history, calendar: calendar)
        let thisWeek = calendar.week(containing: now)

        var streak = weeks.outcome(of: thisWeek) == .met ? 1 : 0
        for earlierWeek in weeksBefore(now, since: history.workouts.min()) {
            let outcome = weeks.outcome(of: earlierWeek)
            if outcome == .missed { break }
            if outcome == .met { streak += 1 }
        }
        return StreakSummary(
            weeks: streak,
            daysThisWeek: weeks.workoutDays(in: thisWeek),
            targetThisWeek: weeks.target(of: thisWeek)
        )
    }

    /// Weeks before the one containing `now`, newest first, back to the week containing `earliest`.
    private func weeksBefore(_ now: Date, since earliest: Date?) -> some Sequence<DateComponents> {
        let firstWeekStart = earliest.flatMap { calendar.dateInterval(of: .weekOfYear, for: $0)?.start }
        return sequence(first: now) { calendar.date(byAdding: .weekOfYear, value: -1, to: $0) }
            .dropFirst()
            .prefix { date in firstWeekStart.map { date >= $0 } ?? false }
            .map(calendar.week(containing:))
    }
}

struct WeekIndex {
    enum Outcome {
        case met
        case paused
        case missed
    }

    private let weeklyTarget: Int
    private let workoutDays: [DateComponents: Set<DateComponents>]
    private let excusedDays: [DateComponents: Set<DateComponents>]
    private let frozenWeeks: Set<DateComponents>

    init(_ history: StreakHistory, calendar: Calendar) {
        func daysByWeek(_ dates: [Date]) -> [DateComponents: Set<DateComponents>] {
            dates.reduce(into: [:]) { days, date in
                days[calendar.week(containing: date), default: []].insert(calendar.day(containing: date))
            }
        }
        weeklyTarget = history.weeklyTarget
        workoutDays = daysByWeek(history.workouts)
        excusedDays = daysByWeek(history.excusedDays)
        frozenWeeks = Set(history.frozenWeeks.map(calendar.week(containing:)))
    }

    func workoutDays(in week: DateComponents) -> Int {
        workoutDays[week, default: []].count
    }

    func trained(on day: DateComponents, in week: DateComponents) -> Bool {
        workoutDays[week, default: []].contains(day)
    }

    func target(of week: DateComponents) -> Int {
        max(0, weeklyTarget - excusedDays[week, default: []].count)
    }

    func outcome(of week: DateComponents) -> Outcome {
        let target = target(of: week)
        if target > 0, workoutDays(in: week) >= target { return .met }
        return target == 0 || frozenWeeks.contains(week) ? .paused : .missed
    }
}

extension Calendar {
    // yearForWeekOfYear, not year: the week of 28 Dec to 3 Jan belongs to one year, not two.
    func week(containing date: Date) -> DateComponents {
        dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
    }

    func day(containing date: Date) -> DateComponents {
        dateComponents([.year, .month, .day], from: date)
    }
}
