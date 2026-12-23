import Foundation

/// A day of the week, numbered as `Calendar` numbers them (Sunday is 1), so schedules mean the
/// same thing whichever day a person's week starts on.
public enum Weekday: Int, CaseIterable, Hashable, Identifiable, Sendable {
    case sunday = 1
    case monday
    case tuesday
    case wednesday
    case thursday
    case friday
    case saturday

    /// The day after; Sunday follows Saturday.
    var next: Self {
        Self(rawValue: rawValue + 1) ?? .sunday
    }
}

extension Weekday {
    /// The day itself, so a screen can present one.
    public var id: Self { self }

    /// The seven days in the order `calendar` starts its week.
    public static func ordered(in calendar: Calendar) -> [Self] {
        allCases.sorted { $0.offset(in: calendar) < $1.offset(in: calendar) }
    }

    private func offset(in calendar: Calendar) -> Int {
        (rawValue - calendar.firstWeekday + Self.allCases.count) % Self.allCases.count
    }

    /// The first day with this weekday that isn't over by `moment`, as its start.
    public func date(onOrAfter moment: Date, calendar: Calendar) -> Date {
        let today = calendar.startOfDay(for: moment)
        let days = (rawValue - calendar.component(.weekday, from: today) + Self.allCases.count) % Self.allCases.count
        return calendar.date(byAdding: .day, value: days, to: today) ?? today
    }

    /// The weekday of the day containing `date`.
    public init?(of date: Date, calendar: Calendar) {
        self.init(rawValue: calendar.component(.weekday, from: date))
    }
}
