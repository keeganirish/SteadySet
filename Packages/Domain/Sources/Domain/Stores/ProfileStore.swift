/// Reads and writes the person's ``UserProfile``, with the same guarantees as ``ExerciseStore``.
public protocol ProfileStore: Sendable {
    /// The saved profile, or `nil` until the person first changes a preference.
    func profile() async throws -> UserProfile?

    /// Saves the profile.
    func save(_ profile: UserProfile) async throws
}
