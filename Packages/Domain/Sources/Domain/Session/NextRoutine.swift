import Foundation

extension Routine {
    /// The routine to suggest next: one never trained, else the one trained longest ago.
    ///
    /// A rotation rather than a weekday schedule, so a missed day shifts the plan instead of
    /// skipping a routine, and it needs no setup.
    ///
    /// - Parameters:
    ///   - routines: Candidates in display order, which breaks ties.
    ///   - workouts: Finished workouts in any order; ones without a routine are ignored.
    public static func next(from routines: [Routine], after workouts: [Workout]) -> Routine? {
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
