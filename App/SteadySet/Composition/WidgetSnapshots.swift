import Domain
import Foundation
import OSLog
import Snapshot
import WidgetKit

/// Writes the summary snapshot widgets read (ADR 0005) and asks WidgetKit to reload them.
struct WidgetSnapshots: Sendable {
    // Today plus a week of midnights, so widgets stay right for a week without the app.
    private static let days = 8
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "widgets")

    let workouts: any WorkoutStore
    let routines: any RoutineStore
    let file: SnapshotFile?
    let calendar: Calendar
    let now: @Sendable () -> Date

    /// Rebuilds the snapshot from the stores. Widgets are a convenience, so a failure is logged
    /// and the stale snapshot stays until the next write.
    func publish() async {
        guard let file else { return }
        do {
            let snapshot = SummarySnapshot(
                routines: try await routines.routines(),
                workouts: try await workouts.finishedWorkouts(),
                activeRoutineID: try await workouts.unfinishedWorkout()?.routineID,
                now: now(),
                calendar: calendar,
                days: Self.days
            )
            try file.write(snapshot)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            Self.logger.error("Widget snapshot not written: \(error.localizedDescription, privacy: .public)")
        }
    }
}
