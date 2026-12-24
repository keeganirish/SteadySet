import Domain
import os

/// The person's unit and default rest, which features read synchronously and setup or Settings
/// can change at any time. The standard defaults until the stored profile is read.
final class ProfilePreferences: Sendable {
    /// Where the profile is kept.
    let profiles: any ProfileStore
    private let preferences = OSAllocatedUnfairLock(initialState: Preferences.standard)

    init(profiles: any ProfileStore) {
        self.profiles = profiles
    }

    /// The preferences now.
    var current: Preferences {
        preferences.withLock { $0 }
    }

    /// Takes the preferences from a saved profile.
    func update(from profile: UserProfile) {
        preferences.withLock { $0 = profile.preferences }
    }

    /// Reads the stored profile and applies its preferences, or the standard ones when there is
    /// none, so a change shows at once.
    @discardableResult
    func refresh() async throws -> UserProfile? {
        let profile = try await profiles.profile()
        preferences.withLock { $0 = profile?.preferences ?? .standard }
        return profile
    }
}
