import Domain
import Foundation

/// A ``HealthRecorder`` that keeps saved workouts in memory and allows saving only when told to.
public actor RecordingHealth: HealthRecorder {
    /// Workouts saved while saving was on, in order.
    public private(set) var recorded: [Workout] = []
    /// Workouts whose copies were deleted while saving was on, in order.
    public private(set) var removed: [Workout] = []
    private var enabled: Bool
    private let allowsAccess: Bool

    /// A recorder that starts `enabled`, and grants permission when asked only if `allowsAccess`.
    public init(enabled: Bool = false, allowsAccess: Bool = true) {
        self.enabled = enabled
        self.allowsAccess = allowsAccess
    }

    /// Whether saving is on.
    public func isEnabled() -> Bool {
        enabled
    }

    /// Turns saving on when allowed, or off.
    public func setEnabled(_ enabled: Bool) -> Bool {
        self.enabled = enabled && allowsAccess
        return self.enabled
    }

    /// Keeps finished workouts while saving is on.
    public func record(_ workout: Workout) {
        guard enabled, workout.endedAt != nil, workout.deletedAt == nil else { return }
        recorded.append(workout)
    }

    /// Keeps workouts whose copies were deleted while saving is on.
    public func remove(_ workout: Workout) {
        guard enabled else { return }
        removed.append(workout)
    }
}
