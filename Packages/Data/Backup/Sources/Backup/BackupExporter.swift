import Domain
import Foundation

/// Writes everything the person has stored into one JSON file they can keep outside the app.
public struct BackupExporter: DataExporter {
    private let stores: BackupStores
    private let now: @Sendable () -> Date

    /// An exporter reading `stores` and stamping files with `now`.
    public init(stores: BackupStores, now: @escaping @Sendable () -> Date) {
        self.stores = stores
        self.now = now
    }

    /// The backup file's contents: the profile, the person's own and changed exercises,
    /// routines, and every workout with its sets, including one still in progress.
    public func exportAll() async throws -> Data {
        var workouts = try await stores.workouts.finishedWorkouts()
        if let unfinished = try await stores.workouts.unfinishedWorkout() {
            workouts.insert(unfinished, at: 0)
        }
        var workoutRecords: [WorkoutRecord] = []
        for workout in workouts {
            let sets = try await stores.workouts.sets(inWorkout: workout.id)
            workoutRecords.append(WorkoutRecord(workout, sets: sets))
        }
        let records = BackupRecords(
            version: BackupRecords.currentVersion,
            exportedAt: now(),
            profile: try await stores.profiles.profile().map(ProfileRecord.init),
            exercises: try await stores.exercises.exercises().map(ExerciseRecord.init),
            routines: try await stores.routines.routines().map(RoutineRecord.init),
            workouts: workoutRecords
        )
        return try BackupRecords.encoder.encode(records)
    }
}

/// The stores a backup reads from and restores into.
public struct BackupStores: Sendable {
    let profiles: any ProfileStore
    let exercises: any ExerciseStore
    let routines: any RoutineStore
    let workouts: any WorkoutStore

    /// Collects the stores.
    public init(
        profiles: any ProfileStore,
        exercises: any ExerciseStore,
        routines: any RoutineStore,
        workouts: any WorkoutStore
    ) {
        self.profiles = profiles
        self.exercises = exercises
        self.routines = routines
        self.workouts = workouts
    }
}
