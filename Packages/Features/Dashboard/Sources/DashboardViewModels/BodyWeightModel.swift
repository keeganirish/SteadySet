import Domain
import Foundation
import Observation

/// What the body weight log needs from the app, injected so tests control storage and time.
public struct BodyWeightDependencies: Sendable {
    let store: any BodyMetricStore
    let revisions: RevisionClock
    let now: @Sendable () -> Date
    let makeID: @Sendable () -> UUID
    let unit: @Sendable () -> WeightUnit

    /// Collects the dependencies; `unit` is read each time, so a change in Settings applies at once.
    public init(
        store: any BodyMetricStore,
        revisions: RevisionClock,
        make: (now: @Sendable () -> Date, id: @Sendable () -> UUID),
        unit: @escaping @Sendable () -> WeightUnit
    ) {
        self.store = store
        self.revisions = revisions
        (now, makeID) = make
        self.unit = unit
    }
}

/// One body weight entry as the log shows it.
public struct BodyWeightEntry: Identifiable, Equatable, Sendable {
    /// The stored measurement.
    public let metric: BodyMetric
    /// The weight in the person's unit.
    public let value: Double

    /// Identified by the measurement.
    public var id: UUID { metric.id }
    /// When it was measured.
    public var date: Date { metric.measuredAt }
}

/// Body weight the person types in, newest first, with add and delete.
@MainActor
@Observable
public final class BodyWeightModel {
    /// Entries, newest first.
    public private(set) var entries: [BodyWeightEntry] = []
    /// The last error, until the screen shows it and clears it.
    public var failure: DashboardFailure?

    private let dependencies: BodyWeightDependencies

    /// A log backed by `dependencies`.
    public init(dependencies: BodyWeightDependencies) {
        self.dependencies = dependencies
    }

    /// The unit entries are shown and typed in.
    public var unit: WeightUnit { dependencies.unit() }

    /// Reads the stored entries.
    public func load() async {
        do {
            let unit = unit
            entries = try await dependencies.store.bodyWeights().compactMap { metric in
                guard case .bodyWeight(let weight) = metric.measurement else { return nil }
                return BodyWeightEntry(metric: metric, value: weight.value(in: unit))
            }
        } catch {
            failure = .loadFailed
        }
    }

    /// Logs `value` in ``unit`` as measured now. A value that isn't a possible weight is refused.
    public func add(_ value: Double) async {
        guard value > 0, let weight = Weight(value, unit) else {
            failure = .invalidValue
            return
        }
        let metric = BodyMetric(
            id: dependencies.makeID(),
            measurement: .bodyWeight(weight),
            measuredAt: dependencies.now(),
            revision: await dependencies.revisions.next()
        )
        await save(metric)
    }

    /// Soft-deletes an entry.
    public func remove(_ entry: BodyWeightEntry) async {
        var removed = entry.metric
        removed.deletedAt = dependencies.now()
        removed.revision = await dependencies.revisions.next()
        await save(removed)
    }

    private func save(_ metric: BodyMetric) async {
        do {
            try await dependencies.store.save(metric)
        } catch {
            failure = .saveFailed
            return
        }
        await load()
    }
}
