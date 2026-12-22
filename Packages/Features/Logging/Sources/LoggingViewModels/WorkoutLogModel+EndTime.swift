import Domain
import Foundation

/// A finished workout's end time, opened to correct.
public struct EndTimeEdit: Identifiable, Sendable {
    let workout: Workout
    /// The end time as stored.
    public let endedAt: Date
    /// Times it can move to: not before the last set done, and not in the future.
    public let range: ClosedRange<Date>

    /// Identified by workout.
    public var id: UUID { workout.id }
}

extension WorkoutLogModel {
    /// Opens the end time of the workout just finished, or of the past one being corrected.
    public func editEndTime() async -> EndTimeEdit? {
        guard let finished = recap?.workout ?? workout, let endedAt = finished.endedAt else { return nil }
        do {
            let sets = try await dependencies.workouts.sets(inWorkout: finished.id)
            let earliest = max(sets.compactMap(\.completedAt).max() ?? finished.startedAt, finished.startedAt)
            let range = earliest...max(earliest, dependencies.now())
            return EndTimeEdit(workout: finished, endedAt: endedAt, range: range)
        } catch {
            failure = .loadFailed
            return nil
        }
    }

    /// Saves a corrected end time, kept within the edit's range, and updates the Apple Health copy.
    public func saveEndTime(_ endedAt: Date, for edit: EndTimeEdit) async {
        let revision = await dependencies.revisions.next()
        // A note typed since the edit was opened belongs to the same record, so it's kept.
        var changed = workout?.id == edit.id ? workout ?? edit.workout : edit.workout
        changed.endedAt = min(max(endedAt, edit.range.lowerBound), edit.range.upperBound)
        changed.revision = revision
        do {
            try await dependencies.workouts.save(changed, sets: [])
        } catch {
            failure = .saveFailed
            return
        }
        if workout?.id == edit.id { workout = changed }
        if recap?.id == edit.id { recap?.workout = changed }
        await dependencies.health?.record(changed)
    }
}
