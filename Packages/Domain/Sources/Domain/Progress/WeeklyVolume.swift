import Foundation

/// Weight lifted in one week, for the Weekly volume widget.
public struct WeekVolume: Equatable, Sendable {
    /// The first day of the week, at midnight.
    public let start: Date
    /// The sum of weight times reps over the week's completed working sets.
    public let grams: Int

    /// Volume `grams` for the week starting `start`.
    public init(start: Date, grams: Int) {
        self.start = start
        self.grams = grams
    }

    /// The volume in `unit`. A week's volume is often above ``Weight/maximum``, so it isn't a
    /// ``Weight``.
    public func volume(in unit: WeightUnit) -> Double {
        Double(grams) / unit.gramsPerUnit
    }

    /// The `count` weeks up to and including the one containing `now`, oldest first. Sets are
    /// counted in the week their workout started, so one that runs past midnight on Sunday
    /// stays in one week; warm-ups and unfinished sets don't count.
    public static func weeks(
        _ count: Int,
        of history: (workouts: [Workout], sets: [WorkoutSet]),
        now: Date,
        calendar: Calendar
    ) -> [Self] {
        guard let current = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        let starts = (0..<max(count, 0)).reversed().compactMap { offset in
            calendar.date(byAdding: .weekOfYear, value: -offset, to: current)
        }
        var weekOfWorkout: [UUID: Date] = [:]
        for workout in history.workouts where workout.deletedAt == nil {
            weekOfWorkout[workout.id] = calendar.dateInterval(of: .weekOfYear, for: workout.startedAt)?.start
        }
        var totals: [Date: Int] = [:]
        for set in history.sets where set.kind != .warmUp && set.completedAt != nil && set.deletedAt == nil {
            guard let week = weekOfWorkout[set.workoutID] else { continue }
            totals[week, default: 0] += set.volumeInGrams
        }
        return starts.map { Self(start: $0, grams: totals[$0] ?? 0) }
    }
}
