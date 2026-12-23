import Domain
import Foundation

/// The summary as plain values, one entry per day from today on, so widgets can show the right
/// day after midnight without reading the database or running the app.
public struct SummarySnapshot: Codable, Equatable, Sendable {
    /// What one day of the week came to, mirroring ``PlanDay``.
    public enum DayStatus: String, Codable, Sendable {
        case trained, rest, missed, due, planned
    }

    /// One day in a week row.
    public struct Day: Codable, Equatable, Sendable {
        /// The start of the day.
        public let date: Date
        /// What it came to.
        public let status: DayStatus
    }

    /// The routine due next.
    public struct Next: Codable, Equatable, Sendable {
        /// Identifies the routine for the start action and the link into the app.
        public let routineID: UUID
        /// The routine's name.
        public let name: String
        /// How many exercises it has.
        public let exerciseCount: Int
        /// The day it's due; `nil` for a routine without a schedule.
        public let day: Date?
    }

    /// The summary from `date` until the next entry.
    public struct Entry: Codable, Equatable, Sendable {
        /// When this entry starts to apply.
        public let date: Date
        /// The routine due next, if any.
        public let next: Next?
        /// Days in a row.
        public let streak: Int
        /// The week containing `date`.
        public let week: [Day]
        /// Finished workouts this week.
        public let done: Int
        /// Workout days this week.
        public let planned: Int
    }

    /// Today first, then each following midnight, and the moment a workout in progress past
    /// midnight stops counting for the day before.
    public let entries: [Entry]
    /// The routine of the workout in progress, if one is.
    public let activeRoutineID: UUID?
    /// Records and volume; `nil` in snapshots written before they existed.
    public var progress: ProgressSnapshot?

    /// Builds `days` entries starting at `now`, assuming no further workouts are finished.
    /// `active` is the workout in progress, if one is.
    public init(
        routines: [Routine],
        pastSchedules: [PastSchedule],
        workouts: [Workout],
        active: Workout?,
        now: Date,
        calendar: Calendar,
        days: Int
    ) {
        let today = calendar.startOfDay(for: now)
        let midnights = (1..<max(days, 1)).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let graceEnd = active.flatMap { calendar.endOfGrace(after: $0.startedAt) }
        let changes = Set(midnights + [graceEnd].compactMap(\.self).filter { $0 > now }).sorted()
        entries = ([now] + changes).map { date in
            Entry(
                DaySummary(
                    routines: routines,
                    pastSchedules: pastSchedules,
                    workouts: workouts,
                    active: active,
                    now: date,
                    calendar: calendar
                ),
                at: date
            )
        }
        activeRoutineID = active?.routineID
    }

    /// The entry that applies at `date`: the latest one starting at or before it.
    public func entry(at date: Date) -> Entry? {
        entries.last { $0.date <= date } ?? entries.first
    }
}

extension SummarySnapshot.Entry {
    init(_ summary: DaySummary, at date: Date) {
        self.date = date
        next = summary.next.map { next in
            SummarySnapshot.Next(
                routineID: next.routine.id,
                name: next.routine.name,
                exerciseCount: next.routine.exercises.count,
                day: next.day
            )
        }
        streak = summary.streak
        week = summary.week.map { SummarySnapshot.Day(date: $0.day, status: .init($0.status)) }
        (done, planned) = summary.weekProgress
    }
}

extension SummarySnapshot.DayStatus {
    init(_ status: PlanDay) {
        self =
            switch status {
            case .trained: .trained
            case .rest: .rest
            case .missed: .missed
            case .due: .due
            case .planned: .planned
            }
    }
}
