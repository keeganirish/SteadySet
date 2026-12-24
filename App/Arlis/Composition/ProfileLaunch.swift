import Domain
import Foundation
import OSLog

extension AppDependencies {
    private static let profileLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "profile")

    /// Whether first-launch setup should show. A profile that can't be read counts as set up, so
    /// a storage error never sends the person back through setup over data they already have.
    func needsSetup() async -> Bool {
        do {
            return try await preferences.refresh()?.hasFinishedOnboarding != true
        } catch {
            Self.profileLogger.error("Profile unreadable at launch: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }
}

extension AppDependencies {
    /// Applies the stored profile's unit and rest after setup or Settings saved it. A read
    /// failure keeps the current preferences and is logged with `moment` for context.
    func refreshPreferences(after moment: String) async {
        do {
            try await preferences.refresh()
        } catch {
            Self.profileLogger.error(
                "Profile unreadable after \(moment, privacy: .public): \(error.localizedDescription, privacy: .public)"
            )
        }
    }
}
