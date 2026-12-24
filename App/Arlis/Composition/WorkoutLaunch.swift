import Domain
import Foundation
import LoggingViewModels
import OSLog

extension AppDependencies {
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "widgets")

    /// Starts `routineID`'s workout for a widget, unless one is already in progress, then
    /// refreshes the widgets so they show it as started.
    func startWorkout(routineID: UUID, in log: WorkoutLogModel) async {
        // The app may have been launched just for this, so pick up any unfinished workout first.
        if !log.isActive { await log.restore() }
        await refreshPreferences(after: "a widget start")
        if !log.isActive {
            do {
                if let routine = try await routineStore.routines().first(where: { $0.id == routineID }) {
                    await log.start(routine)
                }
            } catch {
                let reason = error.localizedDescription
                Self.logger.error("Routine for widget start unreadable: \(reason, privacy: .public)")
            }
        }
        await widgets.publish()
    }
}
