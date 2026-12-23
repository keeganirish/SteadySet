import Foundation

/// A day of the week, numbered as `Calendar` numbers them (Sunday is 1), so schedules mean the
/// same thing whichever day a person's week starts on.
public enum Weekday: Int, CaseIterable, Hashable, Sendable {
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
    /// The weekday of the day containing `date`.
    init?(of date: Date, calendar: Calendar) {
        self.init(rawValue: calendar.component(.weekday, from: date))
    }
}
