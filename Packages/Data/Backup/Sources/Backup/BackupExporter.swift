import Domain
import Foundation

/// Writes everything the person has stored into one JSON file they can keep outside the app.
public struct BackupExporter: DataExporter {
    private let stores: BackupStores
    private let now: @Sendable () -> Date
    private let timeZone: TimeZone

    /// An exporter reading `stores`, stamping files with `now` and dating table rows in `timeZone`.
    public init(stores: BackupStores, now: @escaping @Sendable () -> Date, timeZone: TimeZone) {
        self.stores = stores
        self.now = now
        self.timeZone = timeZone
    }

    /// The backup file's contents: the profile, the person's own and changed exercises,
    /// routines including deleted ones, every workout with its sets, including one still in
    /// progress, and body weight.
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
            routines: try await allRoutines().map(RoutineRecord.init),
            workouts: workoutRecords,
            bodyWeights: try await stores.bodyWeights.bodyWeights().compactMap(BodyWeightRecord.init),
            pastSchedules: try await stores.routines.pastSchedules().map(PastScheduleRecord.init)
        )
        return try BackupRecords.encoder.encode(records)
    }

    /// One row per set of every finished workout, oldest first, under a header row.
    public func exportWorkoutTable() async throws -> Data {
        let routines = try await allRoutines()
        let table = WorkoutTable(
            routineNames: Dictionary(routines.map { ($0.id, $0.name) }) { first, _ in first },
            catalog: try await ExerciseCatalog.load(from: stores.exercises),
            unit: try await stores.profiles.profile()?.weightUnit ?? Preferences.standard.unit,
            timeZone: timeZone
        )
        var rows = [WorkoutTable.header]
        for workout in try await stores.workouts.finishedWorkouts().reversed() {
            let sets = try await stores.workouts.sets(inWorkout: workout.id).sorted { $0.position < $1.position }
            rows += sets.map { table.row(for: $0, in: workout) }
        }
        return WorkoutTable.data(rows)
    }

    /// Deleted routines included, so workouts done from them keep their names.
    private func allRoutines() async throws -> [Routine] {
        try await stores.routines.routines() + stores.routines.deletedRoutines()
    }
}

/// The stores a backup reads from and restores into.
public struct BackupStores: Sendable {
    let profiles: any ProfileStore
    let exercises: any ExerciseStore
    let routines: any RoutineStore
    let workouts: any WorkoutStore
    let bodyWeights: any BodyMetricStore

    /// Collects the stores: what the person plans with, and what they logged.
    public init(
        profiles: any ProfileStore,
        exercises: any ExerciseStore,
        routines: any RoutineStore,
        logged: (workouts: any WorkoutStore, bodyWeights: any BodyMetricStore)
    ) {
        self.profiles = profiles
        self.exercises = exercises
        self.routines = routines
        (workouts, bodyWeights) = logged
    }
}
