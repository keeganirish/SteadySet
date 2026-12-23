import Domain
import Foundation
import Observation

/// The routines tab: the person's saved routines, with delete and undo.
@MainActor
@Observable
public final class RoutineListModel {
    /// My Week and every live routine by name.
    public private(set) var week = WeekPlan(routines: [], days: [])
    /// Exercise names for each routine's summary line.
    public private(set) var catalog = ExerciseCatalog([])
    /// The routine just deleted, while the person can still undo it.
    public private(set) var recentlyDeleted: Routine?
    /// The last error, until the screen shows it and clears it.
    public var failure: RoutinesFailure?

    private let dependencies: RoutinesDependencies

    /// A list backed by `dependencies`.
    public init(dependencies: RoutinesDependencies) {
        self.dependencies = dependencies
    }

    /// Reads routines and exercises from storage.
    public func load() async {
        do {
            catalog = try await ExerciseCatalog.load(from: dependencies.exercises)
            week = try await WeekPlan.load(from: dependencies.routines)
        } catch {
            failure = .loadFailed
        }
    }

    /// An editor for `routine`, or for a new routine when `nil`.
    public func makeEditor(for routine: Routine?) -> RoutineEditorModel {
        RoutineEditorModel(
            editing: routine,
            on: routine.map { week.weekdays(of: $0.id) } ?? [],
            dependencies: dependencies
        )
    }

    /// Soft-deletes `routine`; past workouts keep their link to it.
    public func remove(_ routine: Routine) async {
        var deleted = routine
        deleted.deletedAt = dependencies.now()
        guard await save(&deleted) else { return }
        recentlyDeleted = deleted
        await load()
    }

    /// Brings back the routine deleted last.
    public func undoDelete() async {
        guard var restored = recentlyDeleted else { return }
        restored.deletedAt = nil
        guard await save(&restored) else { return }
        recentlyDeleted = nil
        await load()
    }

    /// Stops offering undo, as when the person moves on.
    public func dismissUndo() {
        recentlyDeleted = nil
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
