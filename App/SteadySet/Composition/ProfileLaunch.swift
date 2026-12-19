import Domain
import Foundation
import OSLog

extension AppDependencies {
    private static let profileLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "profile")

    /// Whether first-launch setup should show. A profile that can't be read counts as set up, so
    /// a storage error never sends the person back through setup over data they already have.
    func needsSetup() async -> Bool {
        do {
            return try await refreshUnit()?.hasFinishedOnboarding != true
        } catch {
            Self.profileLogger.error("Profile unreadable at launch: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    /// Reads the stored profile and applies its unit, so weights show in the unit just chosen.
    @discardableResult
    func refreshUnit() async throws -> UserProfile? {
        let profile = try await profiles.profile()
        if let profile {
            unit.update(from: profile)
        }
        return profile
    }
}
