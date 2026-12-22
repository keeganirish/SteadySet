import Domain
import Foundation

/// What a workout just finished came to, shown once as it's saved.
public struct WorkoutRecap: Identifiable, Equatable, Sendable {
    /// The workout, replaced when its end time is corrected.
    var workout: Workout
    /// The routine's name, or `nil` for a workout started without one.
    public let routineName: String?
    /// Checked-off sets, warm-ups included.
    public let sets: Int
    /// Weight times reps over checked-off working sets, in gram-reps.
    public let volumeInGrams: Int
    /// Sets that beat the person's best.
    public let records: Int
    /// The unit the person reads weights in.
    public let unit: WeightUnit

    /// The workout's ID.
    public var id: UUID { workout.id }

    /// When it ended.
    public var endedAt: Date { workout.endedAt ?? workout.startedAt }

    /// From start to finish.
    public var duration: Duration {
        .seconds(endedAt.timeIntervalSince(workout.startedAt))
    }

    /// The volume in ``unit``.
    public var volume: Double {
        unit.amount(ofGrams: volumeInGrams)
    }
}

extension WorkoutLogModel {
    /// The recap of `finished`, worked out before the workout's state is cleared.
    func recap(of finished: Workout) -> WorkoutRecap {
        let done = setList.sets.filter { $0.completedAt != nil }
        let working = done.filter { $0.kind != .warmUp }
        return WorkoutRecap(
            workout: finished,
            routineName: routine?.name,
            sets: done.count,
            volumeInGrams: working.map(\.volumeInGrams).reduce(0, +),
            records: done.filter(isRecord).count,
            unit: dependencies.preferences().unit
        )
    }
}
