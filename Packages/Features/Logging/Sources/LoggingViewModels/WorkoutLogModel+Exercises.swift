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

    private func lastSession(of exerciseID: UUID) async throws -> [WorkoutSet] {
        if let known = lastSessions[exerciseID] { return known }
        let history = try await dependencies.workouts.sets(ofExercise: exerciseID)
        let finished = try await dependencies.workouts.finishedWorkouts()
        earlierSets[exerciseID] = history
        return LastSession.sets(of: exerciseID, in: history, finished: finished)
    }

    // Each insert renumbers, so a set can change twice; only its latest copy is saved.
    private static func merging(_ latest: [WorkoutSet], into earlier: [WorkoutSet]) -> [WorkoutSet] {
        let replaced = Set(latest.map(\.id))
        return earlier.filter { !replaced.contains($0.id) } + latest
    }
}
