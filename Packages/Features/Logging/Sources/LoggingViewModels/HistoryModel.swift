import Domain
import Foundation
import Observation

/// One finished workout as the history list shows it.
public struct HistoryEntry: Identifiable, Sendable {
    /// The workout.
    public let workout: Workout
    /// The routine's name, deleted or not, or `nil` if there was none.
    public let routineName: String?
    /// Exercises in the order done.
    public let exerciseNames: [String]
    /// Sets logged.
    public let setCount: Int

    /// Identified by workout.
    public var id: UUID { workout.id }

    func matches(_ query: String) -> Bool {
        query.isEmpty
            || (routineName?.localizedStandardContains(query) ?? false)
            || exerciseNames.contains { $0.localizedStandardContains(query) }
    }
}

/// Finished workouts, newest first, searchable by routine or exercise, with delete and undo.
@MainActor
@Observable
public final class HistoryModel {
    /// Search text, matched against routine and exercise names.
    public var query = ""
    /// The day picked in the calendar, narrowing the list to workouts started within it.
    public var selectedDay: DateInterval?
    /// The workout just deleted, while the person can still undo it.
    public private(set) var recentlyDeleted: Workout?
    /// The last error, until the screen shows it and clears it.
    public var failure: LoggingFailure?

    private var entries: [HistoryEntry] = []
    private let dependencies: LoggingDependencies

    /// A history backed by `dependencies`.
    public init(dependencies: LoggingDependencies) {
        self.dependencies = dependencies
    }

    /// Entries matching ``query``, newest first.
    public var results: [HistoryEntry] {
        let query = query.trimmingCharacters(in: .whitespaces)
        return entries.filter { entry in
            entry.matches(query) && (selectedDay?.contains(entry.workout.startedAt) ?? true)
        }
    }

    /// When every finished workout started, for marking days in the calendar.
    public var workoutDates: [Date] { entries.map(\.workout.startedAt) }

    /// The current moment, so the calendar opens on this month.
    public var now: Date { dependencies.now() }

    /// Whether anything has been logged at all, as opposed to nothing matching the search.
    public var isEmpty: Bool { entries.isEmpty }

    /// Reads finished workouts with their sets.
    public func load() async {
        do {
            let catalog = try await ExerciseCatalog.load(from: dependencies.exercises)
            let routines = try await dependencies.routines.routines() + dependencies.routines.deletedRoutines()
            let routineNames = Dictionary(routines.map { ($0.id, $0.name) }) { first, _ in first }
            var loaded: [HistoryEntry] = []
            for workout in try await dependencies.workouts.finishedWorkouts() {
                let sets = SetList(try await dependencies.workouts.sets(inWorkout: workout.id))
                loaded.append(
                    HistoryEntry(
                        workout: workout,
                        routineName: workout.routineID.flatMap { routineNames[$0] },
                        exerciseNames: sets.exercises.compactMap { catalog[$0.exerciseID]?.name },
                        setCount: sets.sets.count
                    )
                )
            }
            entries = loaded
        } catch {
            failure = .loadFailed
        }
    }

    /// A log model for correcting one past workout.
    public func makeEditor() -> WorkoutLogModel {
        WorkoutLogModel(dependencies: dependencies)
    }

    /// Soft-deletes a workout and its Apple Health copy; undo brings both back.
    public func remove(_ workout: Workout) async {
        var removed = workout
        removed.deletedAt = dependencies.now()
        guard await save(&removed) else { return }
        entries.removeAll { $0.id == workout.id }
        recentlyDeleted = removed
        await dependencies.health?.remove(removed)
    }

    /// Brings back the workout deleted last.
    public func undoRemove() async {
        guard var restored = recentlyDeleted else { return }
        restored.deletedAt = nil
        guard await save(&restored) else { return }
        recentlyDeleted = nil
        await dependencies.health?.record(restored)
        await load()
    }

    /// Stops offering undo.
    public func dismissUndo() {
        recentlyDeleted = nil
    }

    private func save(_ workout: inout Workout) async -> Bool {
        workout.revision = await dependencies.revisions.next()
        do {
            try await dependencies.workouts.save(workout, sets: [])
            return true
        } catch {
            failure = .saveFailed
            return false
        }
    }
}
