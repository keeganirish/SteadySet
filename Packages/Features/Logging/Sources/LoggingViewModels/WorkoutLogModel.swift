import Domain
import Foundation
import Observation

/// One workout's log: the one in progress, or a past one opened from history to correct.
///
/// Every change is saved as it happens, so a crash or a killed app loses at most the field
/// being typed, and ``restore()`` picks up where the person left off.
@MainActor
@Observable
public final class WorkoutLogModel: Identifiable {
    /// The workout being logged or corrected; `nil` when none is open.
    public internal(set) var workout: Workout?
    /// Its live sets, grouped by exercise for display.
    public internal(set) var setList = SetList([])
    /// The routine it was started from. For a workout in progress, only if it still exists.
    public internal(set) var routine: Routine?
    /// Names, units and rest for each exercise.
    public internal(set) var catalog = ExerciseCatalog([])
    /// What was lifted last time, per exercise, shown beside each set.
    public internal(set) var lastSessions: [UUID: [WorkoutSet]] = [:]
    /// Every set from other workouts, per exercise, for spotting personal records.
    var earlierSets: [UUID: [WorkoutSet]] = [:]
    /// Lifts that reached the top of their rep range last time, by exercise, until applied or dismissed.
    public internal(set) var increases: [UUID: WeightIncrease] = [:]
    /// Unweighted lifts that reached the top of their rep range last time, until dismissed.
    public internal(set) var harderVariations: Set<UUID> = []
    /// The rest timer between sets.
    public let rest: RestTimerModel
    /// The workout just finished, until the person closes its recap.
    public var recap: WorkoutRecap?
    /// The last error, until the screen shows it and clears it.
    public var failure: LoggingFailure?

    let dependencies: LoggingDependencies
    private var isStarting = false

    /// A model with no workout in progress.
    public init(dependencies: LoggingDependencies) {
        self.dependencies = dependencies
        rest = RestTimerModel(dependencies: dependencies)
    }

    /// Whether a workout is in progress.
    public var isActive: Bool { workout != nil && workout?.endedAt == nil }

    /// Opens a finished workout to correct its sets. Last-session hints are left out, since
    /// "last time" means nothing for a past session.
    public func open(_ finished: Workout) async {
        do {
            let sets = try await dependencies.workouts.sets(inWorkout: finished.id)
            catalog = try await ExerciseCatalog.load(from: dependencies.exercises)
            // A deleted routine still names its past workouts.
            let routines = try await dependencies.routines.routines() + dependencies.routines.deletedRoutines()
            routine = routines.first { $0.id == finished.routineID }
            setList = SetList(sets)
            workout = finished
        } catch {
            failure = .loadFailed
        }
    }

    /// Reloads an unfinished workout after a relaunch or crash.
    public func restore() async {
        do {
            guard let unfinished = try await dependencies.workouts.unfinishedWorkout() else { return }
            let sets = try await dependencies.workouts.sets(inWorkout: unfinished.id)
            try await loadContext(routineID: unfinished.routineID, exerciseIDs: Set(sets.map(\.exerciseID)))
            // A widget may have started this workout, or logged to it, while it was being read.
            guard workout == nil else { return }
            setList = SetList(sets)
            workout = unfinished
        } catch {
            failure = .loadFailed
        }
    }

    /// Starts a workout from `routine` with every set planned and prefilled from last session,
    /// or an empty one to add exercises to when `routine` is `nil`. Does nothing while another
    /// workout is in progress or starting, so a double tap can't leave a second one unfinished.
    public func start(_ routine: Routine?) async {
        guard workout == nil, !isStarting else { return }
        isStarting = true
        defer { isStarting = false }
        do {
            try await loadContext(routineID: routine?.id, exerciseIDs: Set(routine?.exercises.map(\.exerciseID) ?? []))
        } catch {
            failure = .loadFailed
            return
        }
        await begin(routine: routine, gymProfileID: routine?.gymProfileID) { started in
            routine.map { plannedSets(of: $0, in: started) } ?? []
        }
    }

    /// Starts a workout that repeats `past`: the same exercises and sets, prefilled with what
    /// was lifted then. Notes, effort and check marks stay with the original.
    public func start(repeating past: Workout) async {
        guard workout == nil, !isStarting else { return }
        isStarting = true
        defer { isStarting = false }
        let sets: [WorkoutSet]
        do {
            sets = try await dependencies.workouts.sets(inWorkout: past.id)
            try await loadContext(routineID: past.routineID, exerciseIDs: Set(sets.map(\.exerciseID)))
        } catch {
            failure = .loadFailed
            return
        }
        await begin(routine: routine, gymProfileID: past.gymProfileID) { started in
            sets.sorted { $0.position < $1.position }.enumerated().map { position, set in
                WorkoutSet(
                    id: dependencies.makeID(),
                    workoutID: started.id,
                    exerciseID: set.exerciseID,
                    position: position,
                    kind: set.kind,
                    reps: set.reps,
                    weight: set.weight,
                    revision: started.revision
                )
            }
        }
    }

    private func begin(routine: Routine?, gymProfileID: UUID?, sets: (Workout) -> [WorkoutSet]) async {
        let revision = await dependencies.revisions.next()
        let started = Workout(
            id: dependencies.makeID(),
            routineID: routine?.id,
            gymProfileID: gymProfileID,
            startedAt: dependencies.now(),
            revision: revision
        )
        let planned = sets(started)
        do {
            try await dependencies.workouts.save(started, sets: planned)
        } catch {
            failure = .saveFailed
            return
        }
        self.routine = routine
        setList = SetList(planned)
        workout = started
    }

    private func plannedSets(of routine: Routine, in workout: Workout) -> [WorkoutSet] {
        routine.plannedSets(
            workoutID: workout.id,
            lastSessions: lastSessions,
            revision: workout.revision,
            makeID: dependencies.makeID
        )
    }

    /// The exercise's name, or an empty string if it no longer exists.
    public func name(of exerciseID: UUID) -> String {
        catalog[exerciseID]?.name ?? ""
    }

    /// Whether `exerciseID` is done with a barbell, so its sets can show the plates to load.
    public func isBarbell(_ exerciseID: UUID) -> Bool {
        catalog[exerciseID]?.equipment == .barbell
    }

    /// The unit weights of `exerciseID` are shown and typed in.
    public func unit(of exerciseID: UUID) -> WeightUnit {
        catalog[exerciseID]?.weightUnit ?? dependencies.preferences().unit
    }

    /// Last session's set in the same place as `set`, for the inline hint.
    /// Warm-ups and working sets are matched separately, so adding warm-ups doesn't shift the hints.
    public func lastTime(for set: WorkoutSet) -> WorkoutSet? {
        let sameKind: (WorkoutSet) -> Bool = { $0.exerciseID == set.exerciseID && $0.kind == set.kind }
        let previous = lastSessions[set.exerciseID, default: []].filter(sameKind)
        let index = setList.sets.filter(sameKind).firstIndex { $0.id == set.id } ?? 0
        return index < previous.count ? previous[index] : nil
    }

    func loadContext(routineID: UUID?, exerciseIDs: Set<UUID>) async throws {
        catalog = try await ExerciseCatalog.load(from: dependencies.exercises)
        routine = try await dependencies.routines.routines().first { $0.id == routineID }
        let finished = try await dependencies.workouts.finishedWorkouts()
        var sessions: [UUID: [WorkoutSet]] = [:]
        var earlier: [UUID: [WorkoutSet]] = [:]
        for exerciseID in exerciseIDs {
            let history = try await dependencies.workouts.sets(ofExercise: exerciseID)
            sessions[exerciseID] = LastSession.sets(of: exerciseID, in: history, finished: finished)
            earlier[exerciseID] = history
        }
        lastSessions = sessions
        earlierSets = earlier
        increases = offeredIncreases()
        harderVariations = Set(
            (routine?.exercises ?? [])
                .filter { $0.outgrewBodyweight(after: lastSessions[$0.exerciseID, default: []]) }
                .map(\.exerciseID)
        )
    }

    private func offeredIncreases() -> [UUID: WeightIncrease] {
        var offers: [UUID: WeightIncrease] = [:]
        for entry in routine?.exercises ?? [] {
            let exerciseID = entry.exerciseID
            offers[exerciseID] = entry.weightIncrease(
                after: lastSessions[exerciseID, default: []],
                isIsolation: ExerciseLibrary.isIsolation(exerciseID),
                unit: unit(of: exerciseID)
            )
        }
        return offers
    }

    func reset() {
        rest.skip()
        workout = nil
        routine = nil
        setList = SetList([])
        lastSessions = [:]
        earlierSets = [:]
        increases = [:]
        harderVariations = []
    }
}
