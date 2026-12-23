import Domain
import Foundation

/// A finished workout as the health store keeps it.
///
/// The health store keeps one copy per sync identifier and replaces it only when a higher
/// version arrives, so saving an edited workout again updates it instead of adding another.
struct HealthWorkout: Equatable, Sendable {
    // The 2024 Adult Compendium of Physical Activities, code 02054: weight training with
    // multiple exercises, 8 to 15 reps, at varied resistance.
    private static let metabolicEquivalent = 3.5
    // The Compendium's value includes the 1 MET spent at rest, which Health counts as resting energy.
    private static let restingEquivalent = 1.0
    private static let secondsPerHour = 3_600.0

    let start: Date
    let end: Date
    let syncIdentifier: String
    /// The revision's wall-clock milliseconds; two edits within one millisecond keep the first.
    let syncVersion: Int
    /// Estimated active energy, or `nil` without a body weight to base it on.
    let kilocalories: Double?

    /// `nil` for a workout still in progress, deleted, or with no duration, none of which
    /// belong in the health store. Active energy is estimated as MET above rest times body
    /// weight in kilograms times hours, when `bodyMassKilograms` is known.
    init?(_ workout: Workout, bodyMassKilograms: Double?) {
        guard let end = workout.endedAt, workout.deletedAt == nil, end > workout.startedAt else { return nil }
        start = workout.startedAt
        self.end = end
        syncIdentifier = Self.syncIdentifier(of: workout)
        syncVersion = Int(workout.revision.milliseconds)
        let hours = end.timeIntervalSince(workout.startedAt) / Self.secondsPerHour
        kilocalories = bodyMassKilograms.map { (Self.metabolicEquivalent - Self.restingEquivalent) * $0 * hours }
    }

    /// The identifier the health store files `workout`'s copy under.
    static func syncIdentifier(of workout: Workout) -> String {
        workout.id.uuidString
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
    /// The most recent body weight in Health, in kilograms, or `nil` if there is none or
    /// reading it isn't allowed.
    func latestBodyMassKilograms() async throws -> Double?
    /// Saves one workout.
    func save(_ workout: HealthWorkout) async throws
    /// Deletes this app's workouts filed under `syncIdentifier`.
    func delete(syncIdentifier: String) async throws
}

/// The ``HealthRecorder`` that writes to Apple Health.
public actor HealthWorkoutRecorder: HealthRecorder {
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
        guard loadEnabled() else { return }
        // Without a body weight the workout is still saved, just without calories.
        let bodyMass = try? await client.latestBodyMassKilograms()
        guard let saved = HealthWorkout(workout, bodyMassKilograms: bodyMass) else { return }
        do {
            try await client.save(saved)
        } catch {
            reportFailure(error)
        }
    }

    /// Deletes `workout`'s copy when saving is on. With saving off, no copy was made or the
    /// person stopped sharing with Health, so nothing is touched.
    public func remove(_ workout: Workout) async {
        guard loadEnabled() else { return }
        do {
            try await client.delete(syncIdentifier: HealthWorkout.syncIdentifier(of: workout))
        } catch {
            reportFailure(error)
        }
    }
}
