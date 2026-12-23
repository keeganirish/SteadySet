import Foundation

/// The workout days the person's plan had until they changed it, so days before the change are
/// still judged by the plan they followed at the time.
public struct PastSchedule: Hashable, Sendable {
    /// Every routine's workout days together; empty when nothing was scheduled.
    public let weekdays: Set<Weekday>
    /// When the plan changed. That whole day belongs to the new schedule. Kept apart from
    /// `revision`, whose time stays ahead for good once the phone's date was set ahead.
    public let endedAt: Date
    /// Seconds from UTC on the phone's clock at `endedAt`, so that day stays the same after the
    /// person changes time zone.
    public let utcOffsetSeconds: Int
    /// The routine change that replaced it, which identifies it.
    public let revision: HybridTimestamp

    /// The schedule in effect until the change at `endedAt`, stamped `revision`.
    public init(weekdays: Set<Weekday>, endedAt: Date, utcOffsetSeconds: Int, revision: HybridTimestamp) {
        self.weekdays = weekdays
        self.endedAt = endedAt
        self.utcOffsetSeconds = utcOffsetSeconds
        self.revision = revision
    }
}

extension PastSchedule {
    /// The start of the day the plan changed, by the clock where it was changed.
    func changeDay(in calendar: Calendar) -> Date {
        let local = calendar.recorded(utcOffsetSeconds: utcOffsetSeconds, at: endedAt)
        return calendar.startOfDay(for: endedAt, datedBy: local)
    }
}

extension PastSchedule: Validatable {
    /// Requires a UTC offset clocks use.
    public func validate() throws(ValidationError) {
        try ValidationError.checkUTCOffset(utcOffsetSeconds)
    }
}

extension [PastSchedule] {
    /// The workout days in effect on `day`; `nil` when the schedule hasn't changed since.
    func weekdays(on day: Date, calendar: Calendar) -> Set<Weekday>? {
        filter { $0.changeDay(in: calendar) > day }.min { $0.endedAt < $1.endedAt }?.weekdays
    }
}
