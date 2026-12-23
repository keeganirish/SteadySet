import Domain
import Foundation
import Observation

/// The routines tab: My Week and the saved routines it's made from, with undo for every change.
@MainActor
@Observable
public final class RoutineListModel {
    /// A change that undo reverses.
    public enum UndoableChange: Hashable, Sendable {
        case deleted(Routine)
        case planned(Weekday, previous: UUID?)
        case autofilled(ReplacedWeek)
    }

    /// My Week and every live routine by name.
    public private(set) var week = WeekPlan(routines: [], days: [])
    /// Exercise names for each routine's summary line.
    public private(set) var catalog = ExerciseCatalog([])
    /// When each routine was last finished; one never done has no entry.
    public private(set) var lastDone: [UUID: Date] = [:]
    /// Search text, matched against routine, exercise and place names.
    public var query = ""
    /// The last change, while the person can still undo it.
    public private(set) var undoable: UndoableChange?
    /// The last error, until the screen shows it and clears it.
    public var failure: RoutinesFailure?

    let dependencies: RoutinesDependencies

    /// A list backed by `dependencies`.
    public init(dependencies: RoutinesDependencies) {
        self.dependencies = dependencies
    }

    /// Whether ``query`` narrows the list.
    public var isSearching: Bool { !trimmedQuery.isEmpty }

    /// Routines matching ``query``, by category.
    public var results: [(category: RoutineCategory, routines: [Routine])] {
        week.groups(in: catalog, matching: trimmedQuery)
    }

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }

    /// Reads routines, exercises and when each routine was last done from storage.
    public func load() async {
        do {
            catalog = try await ExerciseCatalog.load(from: dependencies.exercises)
            week = try await WeekPlan.load(from: dependencies.routines)
            lastDone = week.lastTrained(in: try await dependencies.workouts.finishedWorkouts())
        } catch {
            failure = .loadFailed
        }
    }

    /// An editor for `routine`, or for a new routine when `nil`.
    public func makeEditor(for routine: Routine?) -> RoutineEditorModel {
        RoutineEditorModel(
            editing: routine,
            versions: routine.map { week.versions(of: $0.id) } ?? [],
            dependencies: dependencies
        )
    }

    /// Routines to choose from for `weekday`, starting with the kind of workout it has now.
    public func choices(for weekday: Weekday) -> [(category: RoutineCategory, routines: [Routine])] {
        week.groups(in: catalog, startingWith: week[weekday]?.resolvedCategory(in: catalog))
    }

    /// Plans `routineID` for every `weekday`, or rest when `nil`.
    public func plan(_ routineID: UUID?, on weekday: Weekday) async {
        let previous = week[weekday]?.id
        guard previous != routineID, await store(routineID, on: weekday) else { return }
        undoable = .planned(weekday, previous: previous)
    }

    /// Whether any routine has exercises to send.
    public var canShare: Bool { week.routines.contains { !$0.exercises.isEmpty } }

    /// A choice of routines to send, starting with `routine` or, when `nil`, with all of My Week.
    public func makeShare(of routine: Routine?) -> ShareRoutinesModel {
        ShareRoutinesModel(week: week, catalog: catalog, only: routine, link: dependencies.shareLink)
    }

    /// Soft-deletes `routine`; past workouts keep their link to it, and its days become rest.
    public func remove(_ routine: Routine) async {
        var deleted = routine
        deleted.deletedAt = dependencies.now()
        guard await save(&deleted) else { return }
        undoable = .deleted(deleted)
        await load()
    }

    /// Offers to undo a week filled on another screen.
    public func offerUndo(of replaced: ReplacedWeek) {
        undoable = .autofilled(replaced)
    }

    /// Reverses the last change.
    public func undo() async {
        switch undoable {
        case .deleted(var routine):
            routine.deletedAt = nil
            guard await save(&routine) else { return }
            await load()
        case .planned(let weekday, let previous):
            guard await store(previous, on: weekday) else { return }
        case .autofilled(let replaced):
            guard await restore(replaced) else { return }
        case nil:
            return
        }
        undoable = nil
    }

    /// Stops offering undo, as when the person moves on.
    public func dismissUndo() {
        undoable = nil
    }

    private func restore(_ replaced: ReplacedWeek) async -> Bool {
        let revision = await dependencies.revisions.next()
        let deleted = replaced.added.map { routine in
            var routine = routine
            routine.deletedAt = dependencies.now()
            routine.revision = revision
            return routine
        }
        do {
            let days = PlannedDay.week(replaced.routineIDs, revision: revision)
            try await dependencies.routines.save(deleted, days: days)
        } catch {
            failure = .saveFailed
            return false
        }
        await load()
        return true
    }

    private func store(_ routineID: UUID?, on weekday: Weekday) async -> Bool {
        let day = PlannedDay(
            weekday: weekday,
            routineID: routineID,
            gymProfileID: week.placeID(every: weekday),
            revision: await dependencies.revisions.next()
        )
        do {
            try await dependencies.routines.save([], days: [day])
        } catch {
            failure = .saveFailed
            return false
        }
        await load()
        return true
    }

    private func save(_ routine: inout Routine) async -> Bool {
        routine.revision = await dependencies.revisions.next()
        do {
            try await dependencies.routines.save(routine)
            return true
        } catch {
            failure = .saveFailed
            return false
        }
    }
}
