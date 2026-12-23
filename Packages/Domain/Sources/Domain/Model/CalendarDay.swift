import Foundation

/// A date without a time or zone, so it names the same day after the person travels.
public struct CalendarDay: Hashable, Sendable {
    /// The Gregorian date as sortable text, such as "2026-12-23".
    public let encoded: String

    private static let style = Date.ISO8601FormatStyle(timeZone: .gmt).year().month().day()

    /// The date containing `date` where `calendar` is; the text is Gregorian whatever its calendar.
    public init(containing date: Date, in calendar: Calendar) {
        encoded = date.formatted(Date.ISO8601FormatStyle(timeZone: calendar.timeZone).year().month().day())
    }

    /// Reads a date written by ``encoded``; `nil` for any other text.
    public init?(encoded: String) {
        // Any failure to parse means the text isn't a date. Formatting it again rejects text the
        // parser tolerates, which would otherwise name one day in two ways.
        guard let date = try? Self.style.parse(encoded), date.formatted(Self.style) == encoded else { return nil }
        self.encoded = encoded
    }
}
