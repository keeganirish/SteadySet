import Foundation

extension Workout {
    /// The start of the day this workout counts for in the plan and the streak; `nil` while it's
    /// in progress.
    ///
    /// That's the day it finished, except that one started before midnight and finished by the
    /// end of the grace hour counts for the day it started, so a late session isn't a missed day.
    /// The app never mentions the hour.
    func planDay(in calendar: Calendar) -> Date? {
        guard let endedAt else { return nil }
        let isWithinGrace = calendar.endOfGrace(after: startedAt).map { endedAt <= $0 } ?? false
        return calendar.startOfDay(for: isWithinGrace ? startedAt : endedAt)
    }
}

extension Calendar {
    private static let graceEndHour = 1

    /// 1:00 AM after the day containing `date`: the latest a workout started that day can finish
    /// and still count for it.
    public func endOfGrace(after date: Date) -> Date? {
        self.date(byAdding: .day, value: 1, to: startOfDay(for: date)).flatMap { midnight in
            self.date(bySettingHour: Self.graceEndHour, minute: 0, second: 0, of: midnight)
        }
    }
}
