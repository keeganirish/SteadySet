import Foundation

/// The routine the dashboard suggests, and the day it's planned for.
public struct NextRoutine: Equatable, Sendable {
    /// The routine to do.
    public let routine: Routine
    /// The start of the day it's scheduled for; `nil` for a routine without a schedule.
    public let day: Date?
}

extension Routine {
    /// What to do next: the soonest scheduled routine from today on, skipping any already done
    /// today; or, when no routine has a schedule, the one trained longest ago.
    ///
    /// - Parameters:
    ///   - routines: Candidates in display order, which breaks ties.
    ///   - workouts: Finished workouts in any order; ones without a routine are ignored.
    ///   - now: The current moment; days and weekdays come from `calendar`.
    public static func next(
        from routines: [Routine],
        after workouts: [Workout],
        now: Date,
        calendar: Calendar
    ) -> NextRoutine? {
        let scheduled = routines.filter { !$0.weekdays.isEmpty }
        guard !scheduled.isEmpty else {
            return leastRecentlyTrained(routines, after: workouts).map { NextRoutine(routine: $0, day: nil) }
        }
        let today = calendar.startOfDay(for: now)
        let doneToday = Set(
            workouts.filter { $0.endedAt.map { calendar.isDate($0, inSameDayAs: now) } ?? false }
                .compactMap(\.routineID)
        )
        let daysToCheck = Weekday.allCases.count + 1
        for offset in 0..<daysToCheck {
            guard
                let day = calendar.date(byAdding: .day, value: offset, to: today),
                let weekday = Weekday(rawValue: calendar.component(.weekday, from: day))
            else { continue }
            let due = scheduled.first { routine in
                routine.weekdays.contains(weekday) && (offset > 0 || !doneToday.contains(routine.id))
            }
            if let due { return NextRoutine(routine: due, day: day) }
        }
        return nil
    }

    /// One never trained, else the one trained longest ago, so a rotation carries on after a
    /// missed day.
    static func leastRecentlyTrained(_ routines: [Routine], after workouts: [Workout]) -> Routine? {
        var lastTrained: [UUID: Date] = [:]
        for workout in workouts {
            guard let routineID = workout.routineID, let endedAt = workout.endedAt else { continue }
            lastTrained[routineID] = max(lastTrained[routineID] ?? endedAt, endedAt)
        }
        return routines.min { first, second in
            switch (lastTrained[first.id], lastTrained[second.id]) {
            case (nil, .some): true
            case (.some(let first), .some(let second)): first < second
            default: false
            }
        }
    }
}
