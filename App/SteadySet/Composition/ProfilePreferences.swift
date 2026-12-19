import Domain
import os

/// The person's unit and default rest, which features read synchronously and setup or Settings
/// can change at any time. The standard defaults until the stored profile is read.
final class ProfilePreferences: Sendable {
    private let preferences = OSAllocatedUnfairLock(initialState: Preferences.standard)

    /// The preferences now.
    var current: Preferences {
        preferences.withLock { $0 }
    }

    /// Takes the preferences from a saved profile.
    func update(from profile: UserProfile) {
        preferences.withLock { $0 = profile.preferences }
    }
}
