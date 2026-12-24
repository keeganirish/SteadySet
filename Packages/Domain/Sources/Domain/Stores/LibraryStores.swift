import Foundation

/// Reads and writes the person's own exercises and their changes to built-ins.
///
/// Like ``WorkoutStore``, implementations hide soft-deleted records, validate before saving
/// and skip stale revisions.
public protocol ExerciseStore: Sendable {
    /// Stored exercises, including any built-in the person has changed and any they deleted,
    /// so past workouts keep their names.
    func exercises() async throws -> [Exercise]

    /// Saves a new or changed exercise.
    func save(_ exercise: Exercise) async throws
}

/// Reads and writes the person's profile, with the same guarantees as ``ExerciseStore``.
public protocol ProfileStore: Sendable {
    /// The profile, or nil before the first save.
    func profile() async throws -> UserProfile?

    /// Saves a new or changed profile.
    func save(_ profile: UserProfile) async throws
}

/// Reads and writes routines, with the same guarantees as ``ExerciseStore``.
public protocol RoutineStore: Sendable {
    /// Every live routine.
    func routines() async throws -> [Routine]

    /// Routines the person deleted, so past workouts keep their names.
    func deletedRoutines() async throws -> [Routine]

    /// The weekdays of My Week that were ever planned; the others are rest days.
    func plannedDays() async throws -> [PlannedDay]

    /// Every date that was ever switched to another place.
    func switchedDays() async throws -> [SwitchedDay]

    /// Every live place by name.
    func places() async throws -> [GymProfile]

    /// Saves everything in `changes` in one transaction. Once there are finished workouts to judge,
    /// a change to the workout days also keeps the schedule it replaced.
    func save(_ changes: PlanChanges) async throws

    /// The schedules the plan had before, in no particular order.
    func pastSchedules() async throws -> [PastSchedule]

    /// Saves a schedule read from a backup; one already stored is left as it is.
    func save(_ schedule: PastSchedule) async throws
}

extension RoutineStore {
    /// Saves new or changed routines and days of My Week in one transaction.
    public func save(_ routines: [Routine], days: [PlannedDay]) async throws {
        try await save(PlanChanges(routines: routines, days: days))
    }

    /// Saves one new or changed routine and leaves My Week as it is.
    public func save(_ routine: Routine) async throws {
        try await save([routine], days: [])
    }
}

/// Reads and writes body weights the person typed in, with the same guarantees as
/// ``ExerciseStore``.
public protocol BodyMetricStore: Sendable {
    /// Live body weight entries, newest first.
    func bodyWeights() async throws -> [BodyMetric]

    /// Saves a new or changed measurement; one with `deletedAt` set is hidden from then on.
    func save(_ metric: BodyMetric) async throws
}

/// Removes everything the person has stored on this device, for Settings' delete-all action.
public protocol DataEraser: Sendable {
    /// Permanently deletes every workout, set, routine, exercise, metric and profile. Unlike
    /// other deletes this is not soft: the person asked for the data to be gone.
    func eraseAll() async throws
}

/// Copies everything the person has stored into a file they keep outside the app.
public protocol DataExporter: Sendable {
    /// The file's contents.
    func exportAll() async throws -> Data
    /// Every finished workout's sets as comma-separated values, for a spreadsheet.
    func exportWorkoutTable() async throws -> Data
}

/// Brings a file from ``DataExporter`` back into the stores.
public protocol DataImporter: Sendable {
    /// Checks the whole file, then saves what it holds. A stored record that is newer than the
    /// file's copy is kept.
    func importAll(from data: Data) async throws(DataImportError)
}

/// Why a file couldn't be imported.
public enum DataImportError: Error, Equatable, Sendable {
    /// The file isn't a backup, or a record in it is damaged or invalid; nothing was saved.
    case unreadable
    /// A later version of the app made the file; nothing was saved.
    case newerVersion
    /// Saving failed partway; records saved before the failure stay.
    case saveFailed
}
