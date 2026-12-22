import Domain
import Foundation

/// An in-memory stand-in for the SwiftData repositories, for feature tests on any platform.
///
/// It keeps the contract every real store guarantees: validate before saving, skip stale
/// revisions, and hide soft-deleted records. Call ``setFailsWrites(_:)`` to exercise error paths.
public actor InMemoryStores: BodyMetricStore, DataEraser, ExerciseStore, ProfileStore, RoutineStore, WorkoutStore {
    /// Thrown by every write while ``failsWrites`` is on.
    public struct WriteFailure: Error {}

    private var storedExercises: [UUID: Exercise] = [:]
    private var storedProfiles: [UUID: UserProfile] = [:]
    private var storedRoutines: [UUID: Routine] = [:]
    private var storedSchedules: Set<PastSchedule> = []
    private var storedWorkouts: [UUID: Workout] = [:]
    private var storedSets: [UUID: WorkoutSet] = [:]
    private var storedMetrics: [UUID: BodyMetric] = [:]

    private var failsWrites = false

    /// An empty store.
    public init() {}

    /// Turns write failures on or off.
    public func setFailsWrites(_ fails: Bool) {
        failsWrites = fails
    }

    /// Empties every collection.
    public func eraseAll() throws {
        if failsWrites { throw WriteFailure() }
        storedExercises = [:]
        storedProfiles = [:]
        storedRoutines = [:]
        storedSchedules = []
        storedWorkouts = [:]
        storedSets = [:]
        storedMetrics = [:]
    }

    /// Live body weight entries, newest first.
    public func bodyWeights() -> [BodyMetric] {
        storedMetrics.values.filter { metric in
            guard case .bodyWeight = metric.measurement else { return false }
            return metric.deletedAt == nil
        }
        .sorted { $0.measuredAt > $1.measuredAt }
    }

    /// Validates and stores, keeping the newer revision.
    public func save(_ metric: BodyMetric) throws {
        try write(metric, into: &storedMetrics)
    }

    /// Live exercises, in no particular order.
    public func exercises() -> [Exercise] {
        Array(storedExercises.values)
    }

    /// Validates and stores, keeping the newer revision.
    public func save(_ exercise: Exercise) throws {
        try write(exercise, into: &storedExercises)
    }

    /// The profile, if one was saved.
    public func profile() -> UserProfile? {
        storedProfiles.values.first
    }

    /// Validates and stores, keeping the newer revision.
    public func save(_ profile: UserProfile) throws {
        try write(profile, into: &storedProfiles)
    }

    /// Live routines by name.
    public func routines() -> [Routine] {
        storedRoutines.values.filter { $0.deletedAt == nil }.sorted { $0.name < $1.name }
    }

    /// Deleted routines.
    public func deletedRoutines() -> [Routine] {
        storedRoutines.values.filter { $0.deletedAt != nil }
    }

    /// Validates and stores, keeping the newer revision and the schedule it replaced.
    public func save(_ routine: Routine) throws {
        let before = plannedDays
        try write(routine, into: &storedRoutines)
        if plannedDays != before, !finishedWorkouts().isEmpty {
            storedSchedules.insert(PastSchedule(weekdays: before, revision: routine.revision))
        }
    }

    private var plannedDays: Set<Weekday> {
        routines().reduce(into: []) { $0.formUnion($1.weekdays) }
    }

    /// Schedules the plan had before.
    public func pastSchedules() -> [PastSchedule] {
        Array(storedSchedules)
    }

    /// Stores a schedule from a backup.
    public func save(_ schedule: PastSchedule) throws {
        if failsWrites { throw WriteFailure() }
        storedSchedules.insert(schedule)
    }

    /// The latest live workout without an end.
    public func unfinishedWorkout() -> Workout? {
        storedWorkouts.values.filter { $0.endedAt == nil && $0.deletedAt == nil }.max { $0.startedAt < $1.startedAt }
    }

    /// Live finished workouts, newest first.
    public func finishedWorkouts() -> [Workout] {
        storedWorkouts.values.filter { $0.endedAt != nil && $0.deletedAt == nil }.sorted { $0.startedAt > $1.startedAt }
    }

    /// Live sets of a workout by position.
    public func sets(inWorkout workoutID: UUID) -> [WorkoutSet] {
        storedSets.values.filter { $0.workoutID == workoutID && $0.deletedAt == nil }.sorted {
            $0.position < $1.position
        }
    }

    /// Live sets of an exercise outside deleted workouts.
    public func sets(ofExercise exerciseID: UUID) -> [WorkoutSet] {
        storedSets.values.filter {
            $0.exerciseID == exerciseID && $0.deletedAt == nil && storedWorkouts[$0.workoutID]?.deletedAt == nil
        }
    }

    /// Validates everything first, so an invalid set stores nothing.
    public func save(_ workout: Workout, sets: [WorkoutSet]) throws {
        guard !failsWrites else { throw WriteFailure() }
        try workout.validate()
        try sets.forEach { try $0.validate() }
        try write(workout, into: &storedWorkouts)
        for set in sets {
            try write(set, into: &storedSets)
        }
    }

    private func write<Record: Identifiable<UUID> & Revisioned & Validatable>(
        _ record: Record,
        into records: inout [UUID: Record]
    ) throws {
        guard !failsWrites else { throw WriteFailure() }
        try record.validate()
        records[record.id] = records[record.id].map { $0.merged(with: record) } ?? record
    }
}
