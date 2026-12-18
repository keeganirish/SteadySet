import Domain
import Foundation
import LoggingViewModels
import Persistence
import RoutinesViewModels
import SwiftData

/// The composition root: the one place that creates stores, clocks and IDs and hands them to
/// features, so everything below it is injected and testable (C-08).
@MainActor
struct AppDependencies {
    let routines: RoutinesDependencies
    let logging: LoggingDependencies

    /// Opens the store and wires every feature to it.
    static func live() throws -> Self {
        let useMemory = ProcessInfo.processInfo.arguments.contains(AppConfig.inMemoryStoreArgument)
        let container = try PersistentStore.makeContainer(
            at: useMemory ? .inMemory : .appGroup(identifier: AppConfig.appGroup)
        )
        let defaults = UserDefaults(suiteName: AppConfig.appGroup) ?? .standard
        let workouts = WorkoutRepository(modelContainer: container)
        let exercises = ExerciseRepository(modelContainer: container)
        let routineStore = RoutineRepository(modelContainer: container)
        let revisions = StoredRevisions(defaults: defaults).clock()
        let now: @Sendable () -> Date = { Date() }
        let makeID: @Sendable () -> UUID = { UUID() }
        return Self(
            routines: RoutinesDependencies(
                exercises: exercises,
                routines: routineStore,
                revisions: revisions,
                now: now,
                makeID: makeID,
                unit: .pounds
            ),
            logging: LoggingDependencies(
                stores: .init(workouts: workouts, exercises: exercises, routines: routineStore),
                revisions: revisions,
                alerts: NotificationRestAlerts(now: now),
                time: (now: now, sleep: { try await Task.sleep(for: $0) }),
                makeID: makeID,
                unit: .pounds
            )
        )
    }
}

/// Keeps the revision clock's position across launches, so a device clock set backwards can't
/// produce revisions older than ones already stored (see ``RevisionClock``).
private struct StoredRevisions {
    private static let latestKey = "revisions.latest"

    let defaults: UserDefaults

    func clock() -> RevisionClock {
        let latest = defaults.string(forKey: Self.latestKey).flatMap(HybridTimestamp.init(encoded:))
        let defaults = SharedDefaults(defaults: defaults)
        return RevisionClock(
            resuming: latest,
            node: UUID(),
            now: { Date() },
            persist: { defaults.defaults.set($0.encoded, forKey: Self.latestKey) }
        )
    }
}

private struct SharedDefaults: @unchecked Sendable {  // SAFETY: UserDefaults is documented as thread-safe.
    let defaults: UserDefaults
}
