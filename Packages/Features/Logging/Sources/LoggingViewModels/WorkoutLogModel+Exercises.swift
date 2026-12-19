import Domain
import Foundation

extension WorkoutLogModel {
    /// Adds `exercise` to the workout, with last session's working sets prefilled, or one empty
    /// set the first time. An exercise already in the workout gets its new sets after its own.
    public func addExercise(_ exercise: Exercise) async {
        guard let workout else { return }
        let previous = setList
        let lastTime: [WorkoutSet]
        do {
            lastTime = try await lastSession(of: exercise.id)
        } catch {
            failure = .loadFailed
            return
        }
        catalog = catalog.adding(exercise)
        lastSessions[exercise.id] = lastTime
        let revision = await dependencies.revisions.next()
        let templates = lastTime.filter { $0.kind == .working }
        var changed: [WorkoutSet] = []
        for index in 0..<max(templates.count, 1) {
            let template = templates.indices.contains(index) ? templates[index] : nil
            let set = WorkoutSet(
                id: dependencies.makeID(),
                workoutID: workout.id,
                exerciseID: exercise.id,
                position: setList.sets.count,
                reps: template?.reps ?? 0,
                weight: template?.weight ?? .zero,
                revision: revision
            )
            changed = Self.merging(setList.insert(set, revision: revision), into: changed)
        }
        await commit(changed, reverting: previous)
    }

    /// Moves the exercises at `source` to before `destination`, with all their sets, as a list
    /// reorder reports it.
    public func moveExercises(from source: IndexSet, to destination: Int) async {
        let previous = setList
        let revision = await dependencies.revisions.next()
        await commit(setList.moveExercises(from: source, to: destination, revision: revision), reverting: previous)
    }

    func lastSession(of exerciseID: UUID) async throws -> [WorkoutSet] {
        if let known = lastSessions[exerciseID] { return known }
        let history = try await dependencies.workouts.sets(ofExercise: exerciseID)
        let finished = try await dependencies.workouts.finishedWorkouts()
        earlierSets[exerciseID] = history
        return LastSession.sets(of: exerciseID, in: history, finished: finished)
    }

    // Each insert renumbers, so a set can change twice; only its latest copy is saved.
    static func merging(_ latest: [WorkoutSet], into earlier: [WorkoutSet]) -> [WorkoutSet] {
        let replaced = Set(latest.map(\.id))
        return earlier.filter { !replaced.contains($0.id) } + latest
    }
}
