import Foundation

/// One month laid out in weeks for a calendar, with the days that have a finished workout.
public struct MonthGrid: Equatable, Sendable {
    /// One day of the month.
    public struct Day: Hashable, Sendable {
        /// Midnight at the start of the day, in the grid's calendar.
        public let start: Date
        /// Whether a finished workout started on this day.
        public let hasWorkout: Bool
    }

    /// The whole month.
    public let month: DateInterval
    /// Rows of one week each, starting on the calendar's first weekday. `nil` pads the days
    /// before the 1st and after the last day so every row is full.
    public let weeks: [[Day?]]

    /// The month containing `date`, marking the days on which any of `workoutDates` fall.
    /// `nil` only if `calendar` can't lay out that month.
    public init?(containing date: Date, calendar: Calendar, workoutDates: [Date]) {
        guard let month = calendar.dateInterval(of: .month, for: date),
            let dayCount = calendar.range(of: .day, in: .month, for: date)?.count
        else { return nil }
        let daysPerWeek = calendar.weekdaySymbols.count
        let worked = Set(workoutDates.map { calendar.startOfDay(for: $0) })
        let leading =
            (calendar.component(.weekday, from: month.start) - calendar.firstWeekday + daysPerWeek)
            % daysPerWeek
        let days: [Day?] = (0..<dayCount).map { offset in
            calendar.date(byAdding: .day, value: offset, to: month.start).map {
                Day(start: $0, hasWorkout: worked.contains($0))
            }
        }
        var cells = Array(repeating: Day?.none, count: leading) + days
        cells += Array(repeating: nil, count: (daysPerWeek - cells.count % daysPerWeek) % daysPerWeek)
        self.month = month
        weeks = stride(from: 0, to: cells.count, by: daysPerWeek).map { Array(cells[$0..<$0 + daysPerWeek]) }
    }

    /// Short weekday names in grid order, starting on the calendar's first weekday.
    public static func weekdayInitials(in calendar: Calendar) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let first = calendar.firstWeekday - 1
        return Array(symbols[first...] + symbols[..<first])
    }
}
