import Domain
import Foundation
import Observation

/// The countdown between sets. It runs on wall-clock time, so it stays right while the app
/// is in the background, and a scheduled alert covers the end if the app isn't on screen.
@MainActor
@Observable
public final class RestTimerModel {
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

    /// Starts a rest of `duration`, replacing any rest already running.
    public func start(_ duration: Duration) {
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

    private func run(until end: Date) {
        countdown?.cancel()
        endsAt = end
        changeAlert { await $0.schedule(at: end) }
        let sleep = dependencies.sleep
        let remaining = Duration.seconds(end.timeIntervalSince(dependencies.now()))
        countdown = Task {
            do {
                try await sleep(remaining)
            } catch {
                return  // Cancelled: a newer rest or a skip replaced this one.
            }
            await finish()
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

    private func finish() async {
        countdown = nil
        endsAt = nil
        finishedCount += 1
        await dependencies.alerts.play()
    }
}

extension Duration {
    private static let attosecondsPerSecond = 1e18

    var timeInterval: TimeInterval {
        Double(components.seconds) + Double(components.attoseconds) / Self.attosecondsPerSecond
    }
}
