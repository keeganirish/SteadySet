import Domain
import Foundation
import Observation

/// Workouts from a friend's link: what they hold, and saving them with or without days on My Week.
/// Nothing is stored until the person chooses to.
@MainActor
@Observable
public final class ReceivedWorkoutsModel: Identifiable {
    /// A way to put the workouts on My Week.
    public enum Placement: Hashable, Sendable {
        /// Onto chosen days, keeping the others.
        case add
        /// In place of the whole week.
        case replace
        /// As the week of someone who has none yet.
        case startWeek
    }

    /// Why the link can't be opened; `nil` when it can.
    public private(set) var linkError: WorkoutLinkError?
    /// The workouts as they would be saved, once ``load()`` has matched them with what's stored.
    public private(set) var workouts: ReceivedWorkouts?
    /// My Week and the person's own routines.
    public private(set) var week = WeekPlan(routines: [], days: [])
    /// Every exercise, with the ones the link adds.
    public private(set) var catalog = ExerciseCatalog([])
    /// What saving replaced, so the app can offer to undo it. Set once everything is saved.
    public private(set) var replaced: ReplacedWeek?
    /// The last error, until the screen shows it and clears it.
    public var failure: RoutinesFailure?

    private var isSaving = false
    private let link: URL
    private let dependencies: RoutinesDependencies

    /// Opens `link`, which may come from anyone.
    public init(link: URL, dependencies: RoutinesDependencies) {
        self.link = link
        self.dependencies = dependencies
    }

    /// Reads the link and matches its workouts with the person's routines and exercises.
    public func load() async {
        guard workouts == nil else { return }
        do {
            let shared = try dependencies.shareLink.workouts(in: link)
            let stored = try await ExerciseCatalog.load(from: dependencies.exercises)
            week = try await WeekPlan.load(from: dependencies.routines)
            let received = ReceivedWorkouts(
                shared,
                owned: week.routines,
                catalog: stored,
                revision: await dependencies.revisions.next(),
                makeID: dependencies.makeID
            )
            catalog = received.newExercises.reduce(stored) { $0.adding($1) }
            workouts = received
        } catch let error as WorkoutLinkError {
            linkError = error
        } catch {
            failure = .loadFailed
        }
    }

    /// Whether the person already has every workout, unchanged.
    public var ownsAll: Bool { workouts?.routines.contains(where: \.isNew) == false }

    /// The ways to put the workouts on My Week.
    public var placements: [Placement] {
        let received = workouts?.routines ?? []
        let sessions = received.reduce(0) { $0 + $1.weekdays.count }
        let isWeek = max(sessions, received.count) > 1
        if week.workoutDays.isEmpty { return isWeek ? [.startWeek] : [.add] }
        return isWeek ? [.add, .replace] : [.add]
    }

    /// Equipment the workouts use that the person didn't choose in setup, in a fixed order.
    public var missingEquipment: [Equipment] {
        guard let owned = dependencies.preferences().equipment, let workouts else { return [] }
        let exercises = workouts.routines.flatMap(\.routine.exercises)
        let needed = Set(exercises.compactMap { catalog[$0.exerciseID]?.equipment })
        return Equipment.allCases.filter { $0 != .bodyweight && needed.contains($0) && !owned.contains($0) }
    }

    /// A suggested week with the workouts in it, for the person to adjust and pass to ``save(_:)``.
    public func arrangement(for placement: Placement) -> WeekArrangement {
        let received = workouts?.routines ?? []
        // An empty week has nothing to match, so even one workout starts on the friend's day.
        guard placement == .add, !week.workoutDays.isEmpty else {
            return WeekArrangement(replacing: week.routineIDs, with: received)
        }
        return WeekArrangement(adding: received, to: week, in: catalog)
    }

    /// The friend's or the person's own routine with `id`; `nil` for rest.
    public func routine(_ id: UUID?) -> Routine? {
        workouts?.routines.first { $0.routine.id == id }?.routine ?? week.routines.first { $0.id == id }
    }

    /// The person's own routines to choose from for `weekday`, starting with the kind it has now.
    /// The friend's are left out, because the screen lists them first.
    public func ownChoices(for weekday: Weekday) -> [(category: RoutineCategory, routines: [Routine])] {
        let received = Set(workouts?.routines.map(\.routine.id) ?? [])
        return week.groups(in: catalog, startingWith: week[weekday]?.resolvedCategory(in: catalog))
            .map { ($0.category, $0.routines.filter { !received.contains($0.id) }) }
            .filter { !$0.routines.isEmpty }
    }

    /// Saves the workouts, and My Week as in `arrangement` if there is one, all at once or not at all.
    public func save(_ arrangement: WeekArrangement? = nil) async {
        // A second tap would remember the new week as the one to restore.
        guard let workouts, !isSaving, replaced == nil else { return }
        isSaving = true
        defer { isSaving = false }
        let added = workouts.routines.filter(\.isNew).map(\.routine)
        do {
            let previous = try await dependencies.routines.plannedDays()
            let revision = await dependencies.revisions.next()
            let days = arrangement.map { changedDays(in: $0, revision: revision) } ?? []
            try await dependencies.routines.save(
                PlanChanges(routines: added, days: days, exercises: workouts.newExercises)
            )
            replaced = ReplacedWeek(days: previous, added: added, exercises: workouts.newExercises)
        } catch {
            failure = .saveFailed
        }
    }

    /// Each day that changes keeps the place it is trained at.
    private func changedDays(in arrangement: WeekArrangement, revision: HybridTimestamp) -> [PlannedDay] {
        Weekday.allCases.filter(arrangement.changes).map { weekday in
            PlannedDay(
                weekday: weekday,
                routineID: arrangement.days[weekday],
                gymProfileID: week.placeID(every: weekday),
                revision: revision
            )
        }
    }
}
