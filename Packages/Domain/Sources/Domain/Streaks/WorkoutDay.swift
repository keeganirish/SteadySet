import Foundation

extension Workout {
    /// The start of the day this workout counts for in the plan and the streak; `nil` while it's
    /// in progress.
    ///
    /// That's the day it finished, except that one started before midnight and finished by the
    /// end of the grace hour counts for the day it started, so a late session isn't a missed day.
    /// The app never mentions the hour. Both are read from the clock where the workout ended, so
    /// changing time zone later doesn't move it to another day.
    public func planDay(in calendar: Calendar) -> Date? {
        guard let endedAt else { return nil }
        let local = calendar.recorded(utcOffsetSeconds: utcOffsetSeconds, at: endedAt)
        let isWithinGrace = local.endOfGrace(after: startedAt).map { endedAt <= $0 } ?? false
        return calendar.startOfDay(for: isWithinGrace ? startedAt : endedAt, datedBy: local)
    }
}

extension Calendar {
    private static let graceEndHour = 1
    private static let noon = 12

    /// 1:00 AM after the day containing `date`: the latest a workout started that day can finish
    /// and still count for it.
    public func endOfGrace(after date: Date) -> Date? {
        self.date(byAdding: .day, value: 1, to: startOfDay(for: date)).flatMap { midnight in
            self.date(bySettingHour: Self.graceEndHour, minute: 0, second: 0, of: midnight)
        }
    }

    /// This calendar with the clock a record made at `date` was dated by. It's this calendar
    /// unchanged when the offsets agree, because a fixed offset would lose the zone's clock changes.
    func recorded(utcOffsetSeconds: Int?, at date: Date) -> Calendar {
        guard let utcOffsetSeconds, utcOffsetSeconds != timeZone.secondsFromGMT(for: date),
            let zone = TimeZone(secondsFromGMT: utcOffsetSeconds)
        else { return self }
        var calendar = self
        calendar.timeZone = zone
        return calendar
    }

    /// The start of the day in this calendar that has the date `local` gives `date`.
    func startOfDay(for date: Date, datedBy local: Calendar) -> Date {
        guard local.timeZone != timeZone else { return startOfDay(for: date) }
        // Gregorian dates name a day without the leap months some calendars have.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = local.timeZone
        var parts = gregorian.dateComponents([.year, .month, .day], from: date)
        // Midnight is skipped on some days when clocks change; noon never is.
        parts.hour = Self.noon
        gregorian.timeZone = timeZone
        return startOfDay(for: gregorian.date(from: parts) ?? date)
    }
}
