import Foundation

/// The routine the dashboard suggests, and the day it's planned for.
public struct NextRoutine: Equatable, Sendable {
    /// The routine to do.
    public let routine: Routine
    /// The start of the day it's scheduled for; `nil` for a routine without a schedule.
    public let day: Date?
}

extension Routine {
    /// What to do next: the soonest planned routine from today on, skipping today's once it's
    /// done; or, when nothing is planned, the one trained longest ago.
    ///
    /// - Parameters:
    ///   - week: My Week, and the saved routines to rotate through when it's empty.
    ///   - workouts: Finished workouts in any order; ones without a routine are ignored.
    ///   - now: The current moment; days and weekdays come from `calendar`.
    public static func next(
        from week: WeekPlan,
        after workouts: [Workout],
        now: Date,
        calendar: Calendar
    ) -> NextRoutine? {
        guard !week.workoutDays.isEmpty else {
            return leastRecentlyTrained(week.routines, after: workouts).map { NextRoutine(routine: $0, day: nil) }
        }
        let today = calendar.startOfDay(for: now)
        let doneToday = Set(
            workouts.filter { $0.planDay(in: calendar) == today }.compactMap(\.routineID)
        )
        let daysToCheck = Weekday.allCases.count + 1
        for offset in 0..<daysToCheck {
            guard
                let day = calendar.date(byAdding: .day, value: offset, to: today),
                let due = week.routine(on: day, calendar: calendar),
                offset > 0 || !doneToday.contains(due.id)
            else { continue }
            return NextRoutine(routine: due, day: day)
        }
        return nil
    }

    /// When each routine was last finished, by routine; one never trained has no entry.
    public static func lastTrained(in workouts: [Workout]) -> [UUID: Date] {
        var lastTrained: [UUID: Date] = [:]
        for workout in workouts {
            guard let routineID = workout.routineID, let endedAt = workout.endedAt else { continue }
            lastTrained[routineID] = max(lastTrained[routineID] ?? endedAt, endedAt)
        }
        return lastTrained
    }

    /// One never trained, else the one trained longest ago, so a rotation carries on after a
    /// missed day.
    static func leastRecentlyTrained(_ routines: [Routine], after workouts: [Workout]) -> Routine? {
        let lastTrained = lastTrained(in: workouts)
        return routines.min { first, second in
            switch (lastTrained[first.id], lastTrained[second.id]) {
            case (nil, .some): true
            case (.some(let first), .some(let second)): first < second
            default: false
            }
        }
    }
}
