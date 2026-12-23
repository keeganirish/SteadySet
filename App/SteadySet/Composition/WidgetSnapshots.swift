import Domain
import Foundation
import OSLog
import Snapshot

/// Writes the summary snapshot widgets read (ADR 0005) and reloads the widgets.
struct WidgetSnapshots: Sendable {
    /// Where the snapshot's data comes from.
    struct Sources: Sendable {
        let workouts: any WorkoutStore
        let routines: any RoutineStore
        let exercises: any ExerciseStore
    }

    // Today plus a week of midnights, so widgets stay right for a week without the app.
    private static let days = 8
    // Six weeks of volume, plus next week so the chart rolls over at midnight without the app.
    private static let volumeWeeks = 7
    // How far back to look for a record; older ones aren't recent.
    private static let recordWorkouts = 20
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "widgets")

    let sources: Sources
    /// The unit records and volume are shown in.
    let unit: @Sendable () -> WeightUnit
    let file: SnapshotFile?
    let calendar: Calendar
    let now: @Sendable () -> Date
    /// Tells the system to draw the widgets again.
    let reloadWidgets: @Sendable () -> Void

    /// Rebuilds the snapshot from the stores. Widgets are a convenience, so a failure is logged
    /// and the stale snapshot stays until the next write.
    func publish() async {
        guard let file else { return }
        do {
            let finished = try await sources.workouts.finishedWorkouts()
            var snapshot = SummarySnapshot(
                plan: WeekPlan(routines: try await sources.routines.routines()),
                pastSchedules: try await sources.routines.pastSchedules(),
                workouts: finished,
                active: try await sources.workouts.unfinishedWorkout(),
                now: now(),
                calendar: calendar,
                days: Self.days
            )
            snapshot.progress = try await progress(finished)
            try file.write(snapshot)
            reloadWidgets()
        } catch {
            Self.logger.error("Widget snapshot not written: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func progress(_ finished: [Workout]) async throws -> ProgressSnapshot {
        let nextWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: now()) ?? now()
        let oldest = WeekVolume.weeks(Self.volumeWeeks, of: ([], []), now: nextWeek, calendar: calendar).first?.start
        var sets: [WorkoutSet] = []
        for workout in finished where workout.startedAt >= (oldest ?? .distantFuture) {
            sets += try await sources.workouts.sets(inWorkout: workout.id)
        }
        let weeks = WeekVolume.weeks(Self.volumeWeeks, of: (finished, sets), now: nextWeek, calendar: calendar)
        let record = try await latestRecord(in: finished.prefix(Self.recordWorkouts))
        let catalog = try await ExerciseCatalog.load(from: sources.exercises)
        let name = record.flatMap { catalog[$0.set.exerciseID]?.name } ?? ""
        return ProgressSnapshot(record: record, exerciseName: name, weeks: weeks, unit: unit())
    }

    private func latestRecord(in workouts: ArraySlice<Workout>) async throws -> RecentRecord? {
        for workout in workouts {
            let sets = try await sources.workouts.sets(inWorkout: workout.id)
            var history: [WorkoutSet] = []
            for exerciseID in Set(sets.map(\.exerciseID)) {
                history += try await sources.workouts.sets(ofExercise: exerciseID)
            }
            if let record = RecentRecord(in: sets, history: history) { return record }
        }
        return nil
    }
}
