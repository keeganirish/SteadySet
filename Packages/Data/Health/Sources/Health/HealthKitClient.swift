#if canImport(HealthKit)
import HealthKit
import OSLog

/// Writes and deletes this app's workouts through HealthKit, with an energy estimate based on
/// the latest body weight. Body weight is the only thing read.
final class HealthKitClient: HealthStoreClient, @unchecked Sendable {  // SAFETY: only state is HKHealthStore

    private let store = HKHealthStore()

    private let energy = HKQuantityType(.activeEnergyBurned)
    private let bodyMass = HKQuantityType(.bodyMass)

    func requestWorkoutAccess() async throws -> Bool {
        let workouts = HKObjectType.workoutType()
        try await store.requestAuthorization(toShare: [workouts, energy], read: [bodyMass])
        return store.authorizationStatus(for: workouts) == .sharingAuthorized
    }

    func latestBodyMassKilograms() async throws -> Double? {
        let latest = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: bodyMass)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1
        )
        return try await latest.result(for: store).first?.quantity.doubleValue(for: .gramUnit(with: .kilo))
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
        // Energy is optional: the person may share workouts but not energy.
        if let kilocalories = workout.kilocalories, store.authorizationStatus(for: energy) == .sharingAuthorized {
            let sample = HKQuantitySample(
                type: energy,
                quantity: HKQuantity(unit: .kilocalorie(), doubleValue: kilocalories),
                start: workout.start,
                end: workout.end,
                metadata: [
                    HKMetadataKeySyncIdentifier: Self.energyIdentifier(workout.syncIdentifier),
                    HKMetadataKeySyncVersion: workout.syncVersion,
                ]
            )
            try await add([sample], to: builder)
        }
        try await builder.endCollection(at: workout.end)
        // HealthKit can return no workout and no error, for example while the device is locked.
        guard try await builder.finishWorkout() != nil else { throw HealthSaveError.notSaved }
    }

    private func add(_ samples: [HKSample], to builder: HKWorkoutBuilder) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            builder.add(samples) { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    /// The energy is a sample of its own: deleting the workout alone leaves its calories in the
    /// day's total, and undoing the delete would then add them twice.
    func delete(syncIdentifier: String) async throws {
        try await delete(HKObjectType.workoutType(), syncIdentifier: syncIdentifier)
        guard store.authorizationStatus(for: energy) == .sharingAuthorized else { return }
        try await delete(energy, syncIdentifier: Self.energyIdentifier(syncIdentifier))
    }

    private static func energyIdentifier(_ workoutIdentifier: String) -> String {
        workoutIdentifier + ".energy"
    }

    private func delete(_ type: HKSampleType, syncIdentifier: String) async throws {
        let predicate = HKQuery.predicateForObjects(
            withMetadataKey: HKMetadataKeySyncIdentifier,
            allowedValues: [syncIdentifier]
        )
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            store.deleteObjects(of: type, predicate: predicate) { _, _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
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
            reportFailure: { logger.error("Health update failed: \($0.localizedDescription, privacy: .public)") }
        )
    }
}
#endif
