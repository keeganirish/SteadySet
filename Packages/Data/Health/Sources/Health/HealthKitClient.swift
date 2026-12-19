#if canImport(HealthKit)
import HealthKit
import OSLog

/// Writes workouts through HealthKit. Only workouts are requested, and nothing is read.
final class HealthKitClient: HealthStoreClient, @unchecked Sendable {  // SAFETY: only state is HKHealthStore

    private let store = HKHealthStore()

    func requestWorkoutAccess() async throws -> Bool {
        let workouts = HKObjectType.workoutType()
        try await store.requestAuthorization(toShare: [workouts], read: [])
        return store.authorizationStatus(for: workouts) == .sharingAuthorized
    }

    func save(_ workout: HealthWorkout) async throws {
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = .traditionalStrengthTraining
        let builder = HKWorkoutBuilder(healthStore: store, configuration: configuration, device: .local())
        try await builder.beginCollection(at: workout.start)
        try await builder.addMetadata([
            HKMetadataKeySyncIdentifier: workout.syncIdentifier,
            HKMetadataKeySyncVersion: workout.syncVersion,
        ])
        try await builder.endCollection(at: workout.end)
        // HealthKit can return no workout and no error, for example while the device is locked.
        guard try await builder.finishWorkout() != nil else { throw HealthSaveError.notSaved }
    }
}

extension HealthWorkoutRecorder {
    private static let enabledKey = "health.savesWorkouts"
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "health")

    /// A recorder for this device that keeps the person's choice in `UserDefaults`, or `nil`
    /// where Health isn't available, such as on iPad without the Health app.
    public static func live() -> HealthWorkoutRecorder? {
        guard HKHealthStore.isHealthDataAvailable() else { return nil }
        return HealthWorkoutRecorder(
            client: HealthKitClient(),
            enabled: (
                load: { UserDefaults.standard.bool(forKey: enabledKey) },
                store: { UserDefaults.standard.set($0, forKey: enabledKey) }
            ),
            reportFailure: { logger.error("Workout not saved to Health: \($0.localizedDescription, privacy: .public)") }
        )
    }
}
#endif
