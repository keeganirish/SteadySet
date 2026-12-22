import Foundation

/// The workout days the person's plan had until they changed it, so days before the change are
/// still judged by the plan they followed at the time.
public struct PastSchedule: Hashable, Sendable {
    private static let millisecondsPerSecond = 1_000.0

    /// Every routine's workout days together; empty when nothing was scheduled.
    public let weekdays: Set<Weekday>
    /// The routine change that replaced it. Its time is when this schedule ended.
    public let revision: HybridTimestamp

    /// The schedule in effect until the change `revision` stamped.
    public init(weekdays: Set<Weekday>, revision: HybridTimestamp) {
        self.weekdays = weekdays
        self.revision = revision
    }

    /// When the plan changed. That whole day belongs to the new schedule.
    var endedAt: Date {
        Date(timeIntervalSince1970: Double(revision.milliseconds) / Self.millisecondsPerSecond)
    }
}

extension [PastSchedule] {
    /// The workout days in effect on `day`; `nil` when the schedule hasn't changed since.
    func weekdays(on day: Date, calendar: Calendar) -> Set<Weekday>? {
        filter { calendar.startOfDay(for: $0.endedAt) > day }.min { $0.revision < $1.revision }?.weekdays
    }
}
