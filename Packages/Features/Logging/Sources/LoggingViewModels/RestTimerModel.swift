import Domain
import Foundation
import Observation

/// The countdown between sets. It runs on wall-clock time, so it stays right while the app
/// is in the background, and a scheduled alert covers the end if the app isn't on screen.
@MainActor
@Observable
public final class RestTimerModel {
    /// How late a countdown can finish and still sound: later means the app was suspended
    /// when the rest ended, and the notification has already told the person.
    private static let punctualFinish: TimeInterval = 2

    /// When the current rest ends; `nil` when no rest is running.
    public private(set) var endsAt: Date?
    /// The full length of the current rest, for the progress ring.
    public private(set) var total: Duration = .zero
    /// Counts finished rests, so the view can play feedback each time it changes.
    public private(set) var finishedCount = 0

    private let dependencies: LoggingDependencies
    private(set) var countdown: Task<Void, Never>?
    /// Alert changes run one after another, so a skip can never overtake the next rest's schedule.
    private(set) var alertChanges: Task<Void, Never>?

    init(dependencies: LoggingDependencies) {
        self.dependencies = dependencies
    }

    /// Whether a rest is counting down.
    public var isRunning: Bool { endsAt != nil }

    /// Starts a rest of `duration`, replacing any rest already running. An exercise with no
    /// rest only ends the previous one.
    public func start(_ duration: Duration) {
        guard duration > .zero else { return skip() }
        total = duration
        run(until: dependencies.now().addingTimeInterval(duration.timeInterval))
    }

    /// Adds or removes one step; taking it below zero ends the rest.
    public func adjust(longer: Bool) {
        guard let endsAt else { return }
        let step = RoutineExercise.restAdjustment.timeInterval
        let end = endsAt.addingTimeInterval(longer ? step : -step)
        total = max(.zero, total + (longer ? RoutineExercise.restAdjustment : .zero - RoutineExercise.restAdjustment))
        guard end > dependencies.now() else { return skip() }
        run(until: end)
    }

    /// Ends the rest now, without the end-of-rest alert.
    public func skip() {
        countdown?.cancel()
        countdown = nil
        endsAt = nil
        changeAlert { await $0.cancel() }
    }

    /// Waits until every alert change so far has reached the system, for callers whose
    /// process may be suspended as soon as they return.
    public func alertsSettled() async {
        await alertChanges?.value
    }

    private func run(until end: Date) {
        countdown?.cancel()
        endsAt = end
        let rest = DateInterval(start: end.addingTimeInterval(-total.timeInterval), end: end)
        changeAlert { await $0.schedule(rest) }
        let sleep = dependencies.sleep
        let remaining = Duration.seconds(end.timeIntervalSince(dependencies.now()))
        countdown = Task {
            do {
                try await sleep(remaining)
            } catch {
                return  // Cancelled: a newer rest or a skip replaced this one.
            }
            guard !Task.isCancelled else { return }
            finish(due: end)
        }
    }

    private func changeAlert(_ change: @escaping @Sendable (any RestAlerts) async -> Void) {
        let previous = alertChanges
        let alerts = dependencies.alerts
        alertChanges = Task {
            await previous?.value
            await change(alerts)
        }
    }

    private func finish(due end: Date) {
        countdown = nil
        endsAt = nil
        guard dependencies.now().timeIntervalSince(end) < Self.punctualFinish else {
            return changeAlert { await $0.cancel() }
        }
        finishedCount += 1
        changeAlert { await $0.play() }
    }
}

extension Duration {
    private static let attosecondsPerSecond = 1e18

    var timeInterval: TimeInterval {
        Double(components.seconds) + Double(components.attoseconds) / Self.attosecondsPerSecond
    }
}
