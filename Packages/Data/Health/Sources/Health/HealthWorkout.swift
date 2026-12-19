import Domain
import Foundation

/// A finished workout as the health store keeps it.
///
/// The health store keeps one copy per sync identifier and replaces it only when a higher
/// version arrives, so saving an edited workout again updates it instead of adding another.
struct HealthWorkout: Equatable, Sendable {
    let start: Date
    let end: Date
    let syncIdentifier: String
    /// The revision's wall-clock milliseconds; two edits within one millisecond keep the first.
    let syncVersion: Int

    /// `nil` for a workout still in progress, deleted, or with no duration, none of which
    /// belong in the health store.
    init?(_ workout: Workout) {
        guard let end = workout.endedAt, workout.deletedAt == nil, end > workout.startedAt else { return nil }
        start = workout.startedAt
        self.end = end
        syncIdentifier = workout.id.uuidString
        syncVersion = Int(workout.revision.milliseconds)
    }
}

/// Why a workout didn't reach the health store.
enum HealthSaveError: Error {
    /// The health store finished without saving and gave no reason.
    case notSaved
}

/// The calls ``HealthWorkoutRecorder`` makes to the health store, so tests can stand in for it.
protocol HealthStoreClient: Sendable {
    /// Shows the permission prompt if needed; returns whether saving workouts is allowed.
    func requestWorkoutAccess() async throws -> Bool
    /// Saves one workout.
    func save(_ workout: HealthWorkout) async throws
}

/// Writes finished workouts to Apple Health once the person turns saving on.
public actor HealthWorkoutRecorder {
    private let client: any HealthStoreClient
    private let loadEnabled: @Sendable () -> Bool
    private let storeEnabled: @Sendable (Bool) -> Void
    private let reportFailure: @Sendable (any Error) -> Void

    init(
        client: any HealthStoreClient,
        enabled: (load: @Sendable () -> Bool, store: @Sendable (Bool) -> Void),
        reportFailure: @escaping @Sendable (any Error) -> Void
    ) {
        self.client = client
        (loadEnabled, storeEnabled) = enabled
        self.reportFailure = reportFailure
    }

    /// Whether the person turned saving on.
    public func isEnabled() -> Bool {
        loadEnabled()
    }

    /// Asks for permission when turning on; a declined or failed request leaves saving off.
    public func setEnabled(_ enabled: Bool) async -> Bool {
        // A request that fails is treated like the person declining.
        let isAllowed = enabled ? ((try? await client.requestWorkoutAccess()) ?? false) : false
        storeEnabled(isAllowed)
        return isAllowed
    }

    /// Saves `workout` when saving is on and the workout is finished and not deleted.
    public func record(_ workout: Workout) async {
        guard loadEnabled(), let saved = HealthWorkout(workout) else { return }
        do {
            try await client.save(saved)
        } catch {
            reportFailure(error)
        }
    }
}
