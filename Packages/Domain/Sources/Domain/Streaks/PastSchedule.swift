import Foundation

/// The workout days the person's plan had until they changed it, so days before the change are
/// still judged by the plan they followed at the time.
public struct PastSchedule: Hashable, Sendable {
    /// Every routine's workout days together; empty when nothing was scheduled.
    public let weekdays: Set<Weekday>
    /// When the plan changed. That whole day belongs to the new schedule. Kept apart from
    /// `revision`, whose time stays ahead for good once the phone's date was set ahead.
    public let endedAt: Date
    /// The routine change that replaced it, which identifies it.
    public let revision: HybridTimestamp

    /// The schedule in effect until the change at `endedAt`, stamped `revision`.
    public init(weekdays: Set<Weekday>, endedAt: Date, revision: HybridTimestamp) {
        self.weekdays = weekdays
        self.endedAt = endedAt
        self.revision = revision
    }
}

extension [PastSchedule] {
    /// The workout days in effect on `day`; `nil` when the schedule hasn't changed since.
    func weekdays(on day: Date, calendar: Calendar) -> Set<Weekday>? {
        filter { calendar.startOfDay(for: $0.endedAt) > day }.min { $0.endedAt < $1.endedAt }?.weekdays
    }
}
