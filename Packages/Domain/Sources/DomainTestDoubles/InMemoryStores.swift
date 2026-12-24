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
    private var storedDays: [Weekday: PlannedDay] = [:]
    private var storedSwitches: [CalendarDay: SwitchedDay] = [:]
    private var storedPlaces: [UUID: GymProfile] = [:]
    private var storedSchedules: Set<PastSchedule> = []
    private var storedWorkouts: [UUID: Workout] = [:]
    private var storedSets: [UUID: WorkoutSet] = [:]
    private var storedMetrics: [UUID: BodyMetric] = [:]

    private var failsWrites = false
    /// How many times sets were read, so tests can catch a query per workout.
    public private(set) var setReads = 0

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
        storedDays = [:]
        storedSwitches = [:]
        storedPlaces = [:]
        storedSchedules = []
        storedWorkouts = [:]
        storedSets = [:]
        storedMetrics = [:]
    }

    /// Live body weight entries, newest first.
    public func bodyWeights() -> [BodyMetric] {
        storedMetrics.values.filter { $0.deletedAt == nil }.sorted { $0.measuredAt > $1.measuredAt }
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

    /// The days saved here.
    public func plannedDays() -> [PlannedDay] {
        Array(storedDays.values)
    }

    /// The switched dates saved here.
    public func switchedDays() -> [SwitchedDay] {
        Array(storedSwitches.values)
    }

    /// Live places by name.
    public func places() -> [GymProfile] {
        storedPlaces.values.filter { $0.deletedAt == nil }.sorted { $0.name < $1.name }
    }

    /// Validates everything first, then stores, keeping newer revisions. Unlike the real store, it
    /// doesn't keep the schedule a change replaces; tests save one themselves.
    public func save(_ changes: PlanChanges) throws {
        try changes.routines.forEach { try $0.validate() }
        try changes.places.forEach { try $0.validate() }
        try changes.exercises.forEach { try $0.validate() }
        for routine in changes.routines { try write(routine, into: &storedRoutines) }
        for day in changes.days { try write(day, into: &storedDays) }
        for switched in changes.switchedDays { try write(switched, into: &storedSwitches) }
        for place in changes.places { try write(place, into: &storedPlaces) }
        for exercise in changes.exercises { try write(exercise, into: &storedExercises) }
    }

    /// The schedules saved here.
    public func pastSchedules() -> [PastSchedule] {
        Array(storedSchedules)
    }

    /// Stores a past schedule.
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
        setReads += 1
        return storedSets.values.filter { $0.workoutID == workoutID && $0.deletedAt == nil }.sorted {
            $0.position < $1.position
        }
    }

    /// Live sets of every live workout by position.
    public func setsByWorkout() -> [UUID: [WorkoutSet]] {
        setReads += 1
        let live = storedSets.values.filter { $0.deletedAt == nil && storedWorkouts[$0.workoutID]?.deletedAt == nil }
        return Dictionary(grouping: live.sorted { $0.position < $1.position }) { $0.workoutID }
    }

    /// Live sets of an exercise outside deleted workouts.
    public func sets(ofExercise exerciseID: UUID) -> [WorkoutSet] {
        setReads += 1
        return storedSets.values.filter {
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

    private func write<Record: Identifiable & Revisioned & Validatable>(
        _ record: Record,
        into records: inout [Record.ID: Record]
    ) throws {
        guard !failsWrites else { throw WriteFailure() }
        try record.validate()
        records[record.id] = records[record.id].map { $0.merged(with: record) } ?? record
    }
}
