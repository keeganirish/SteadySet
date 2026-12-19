import Domain
import os

/// The person's weight unit, which features read synchronously while formatting and setup or
/// Settings can change at any time. Pounds until the stored profile is read.
final class UnitPreference: Sendable {
    private let unit = OSAllocatedUnfairLock(initialState: WeightUnit.pounds)

    /// The unit now.
    var current: WeightUnit {
        unit.withLock { $0 }
    }

    /// Takes the unit from a saved profile.
    func update(from profile: UserProfile) {
        unit.withLock { $0 = profile.weightUnit }
    }
}
