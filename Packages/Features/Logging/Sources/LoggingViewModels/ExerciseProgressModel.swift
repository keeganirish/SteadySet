import Domain
import Foundation
import Observation

/// What an exercise's progress chart plots per workout.
public enum ProgressMetric: CaseIterable, Sendable {
    /// The best estimated one-rep max.
    case estimatedOneRepMax
    /// The heaviest weight lifted.
    case topWeight
    /// Weight times reps over every set.
    case volume
    /// Reps over every set.
    case reps
}

/// One workout's value on the chart.
public struct ProgressPoint: Identifiable, Equatable, Sendable {
    /// When the workout started.
    public let date: Date
    /// The value in the exercise's unit, or a rep count.
    public let value: Double

    /// Workouts start at distinct times, so the date identifies the point.
    public var id: Date { date }
}

/// One exercise's results across finished workouts, for its progress chart.
@MainActor
@Observable
public final class ExerciseProgressModel {
    /// The exercise charted.
    public let exerciseID: UUID
    /// The unit weights and volume are shown in.
    public let unit: WeightUnit
    /// The metric on the chart.
    public var metric: ProgressMetric = .estimatedOneRepMax
    /// Whether ``load()`` has finished, so the screen doesn't flash its empty state first.
    public private(set) var hasLoaded = false
    /// The last error, until the screen shows it and clears it.
    public var failure: LoggingFailure?

    private var sessions: [ExerciseSession] = []
    private let dependencies: LoggingDependencies

    /// A chart of `exerciseID` in `unit`, read through `dependencies`.
    public init(exerciseID: UUID, unit: WeightUnit, dependencies: LoggingDependencies) {
        self.exerciseID = exerciseID
        self.unit = unit
        self.dependencies = dependencies
    }

    /// Each finished workout's value of ``metric``, oldest first. Workouts with no estimate are left out.
    public var points: [ProgressPoint] {
        sessions.compactMap { session in
            value(of: session).map { ProgressPoint(date: session.date, value: $0) }
        }
    }

    /// Every finished session of the exercise, newest first, for the list under the chart.
    public var recentSessions: [ExerciseSession] { sessions.reversed() }

    /// The highest value of ``metric``, or `nil` with nothing to chart.
    public var best: Double? { points.map(\.value).max() }

    /// Reads the exercise's finished sessions. Bodyweight lifts open on reps, since their weights are all zero.
    public func load() async {
        do {
            let workouts = try await dependencies.workouts.finishedWorkouts()
            let sets = try await dependencies.workouts.sets(ofExercise: exerciseID)
            sessions = ExerciseSession.history(of: exerciseID, in: (workouts, sets))
            if !sessions.isEmpty, sessions.allSatisfy({ $0.topWeight == .zero }) {
                metric = .reps
            }
        } catch {
            failure = .loadFailed
        }
        hasLoaded = true
    }

    private func value(of session: ExerciseSession) -> Double? {
        switch metric {
        case .estimatedOneRepMax: session.estimatedOneRepMax?.value(in: unit)
        case .topWeight: session.topWeight.value(in: unit)
        case .volume: session.volume(in: unit)
        case .reps: Double(session.reps)
        }
    }
}

extension WorkoutLogModel {
    /// The progress chart of one exercise in this workout.
    public func progress(of exerciseID: UUID) -> ExerciseProgressModel {
        ExerciseProgressModel(exerciseID: exerciseID, unit: unit(of: exerciseID), dependencies: dependencies)
    }
}
