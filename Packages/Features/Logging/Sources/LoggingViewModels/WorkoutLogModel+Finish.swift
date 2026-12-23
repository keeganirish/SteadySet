import Domain
import Foundation

extension WorkoutLogModel {
    /// Whether any set has been checked off, which is what makes a workout worth saving.
    public var hasCompletedSets: Bool {
        setList.sets.contains { $0.completedAt != nil }
    }

    // Longer than any rest between sets, so a workout still being trained isn't questioned.
    private static let forgottenAfter: TimeInterval = 3_600
    // Long enough to put the weights away.
    private static let wrapUp: TimeInterval = 300

    /// When the last set was checked off, if that was so long ago that the person probably
    /// forgot to finish; `nil` otherwise.
    public var forgottenSince: Date? {
        guard let last = setList.sets.compactMap(\.completedAt).max(),
            dependencies.now().timeIntervalSince(last) > Self.forgottenAfter
        else { return nil }
        return last
    }

    /// Ends the workout now or, when it was forgotten, five minutes after its last set. The end
    /// time can be corrected afterwards with ``editEndTime()``.
    ///
    /// Sets that were planned but never checked off are removed, so history shows only what was
    /// done. With `updatingRoutine`, the routine's targets become what was done today. A saved
    /// workout is also copied to Apple Health when the person turned that on.
    public func finish(updatingRoutine: Bool) async {
        let revision = await dependencies.revisions.next()
        guard var finished = workout else { return }
        let now = dependencies.now()
        // A clock set back during the workout can't leave one that ends before it starts, which
        // could never be saved.
        let end = max(forgottenSince?.addingTimeInterval(Self.wrapUp) ?? now, finished.startedAt)
        finished.end(at: end, in: dependencies.timeZone)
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
