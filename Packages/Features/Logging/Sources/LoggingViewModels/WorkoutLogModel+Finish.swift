import Domain
import Foundation

extension WorkoutLogModel {
    /// Whether any set has been checked off, which is what makes a workout worth saving.
    public var hasCompletedSets: Bool {
        setList.sets.contains { $0.completedAt != nil }
    }

    /// Ends the workout. Sets that were planned but never checked off are removed, so history
    /// shows only what was done. With `updatingRoutine`, the routine's targets become what was
    /// done today. A saved workout is also copied to Apple Health when the person turned that on.
    public func finish(updatingRoutine: Bool) async {
        let revision = await dependencies.revisions.next()
        guard var finished = workout else { return }
        let now = dependencies.now()
        // A clock set back during the workout can't leave one that ends before it starts, which
        // could never be saved.
        finished.endedAt = max(now, finished.startedAt)
        finished.revision = revision
        var unchecked = setList.sets.filter { $0.completedAt == nil }
        for index in unchecked.indices {
            unchecked[index].deletedAt = now
            unchecked[index].revision = revision
        }
        do {
            try await dependencies.workouts.save(finished, sets: unchecked)
        } catch {
            failure = .saveFailed
            return
        }
        let updated = routine?.updated(toMatch: setList.sets, revision: revision, makeID: dependencies.makeID)
        recap = recap(of: finished)
        // The workout is stored, so the screen moves on before the slower Apple Health copy.
        reset()
        if updatingRoutine, let updated { await save(updated) }
        await dependencies.health?.record(finished)
    }

    /// Throws the workout away; it's soft-deleted, so it never appears in history or last-session values.
    public func discard() async {
        guard var discarded = workout else { return }
        discarded.deletedAt = dependencies.now()
        discarded.revision = await dependencies.revisions.next()
        do {
            try await dependencies.workouts.save(discarded, sets: [])
        } catch {
            failure = .saveFailed
            return
        }
        reset()
    }

    func save(_ routine: Routine) async {
        do {
            try await dependencies.routines.save(routine)
        } catch {
            // The workout itself is already saved; only the routine update is lost, and the
            // person is told so they can edit the routine by hand.
            failure = .saveFailed
        }
    }
}
