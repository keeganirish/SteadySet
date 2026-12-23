import Domain
import DomainTestDoubles
import Foundation

@testable import LoggingViewModels

/// Records what the rest timer asked of the alerts, in order.
actor RecordedAlerts: RestAlerts {
    enum Event: Equatable {
        case scheduled(DateInterval)
        case cancelled
        case played
    }

    private(set) var events: [Event] = []

    func schedule(_ rest: DateInterval) { events.append(.scheduled(rest)) }
    func cancel() { events.append(.cancelled) }
    func play() { events.append(.played) }
}

/// Stores, alerts, a fixed clock and predictable IDs for one test.
struct LoggingFixture {
    private static let nowSeconds: TimeInterval = 1_797_000_000
    private static let repRange = 5...8
    static let now = Date(timeIntervalSince1970: nowSeconds)
    static let timeZone = TimeZone(identifier: "Asia/Tokyo") ?? .gmt

    let stores = InMemoryStores()
    let ids = SequentialIDs()
    let alerts = RecordedAlerts()
    let health = RecordingHealth(enabled: true)
    let dependencies: LoggingDependencies

    /// `restEnds` decides whether a rest runs to its end or stays running for the test, and
    /// `now` is the clock.
    init(restEnds: Bool = false, now: @escaping @Sendable () -> Date = { Self.now }) {
        let ids = ids
        dependencies = LoggingDependencies(
            stores: .init(workouts: stores, exercises: stores, routines: stores, health: health),
            revisions: RevisionClock(resuming: nil, node: ids.make(), now: now, persist: { _ in }),
            alerts: alerts,
            time: .init(now: now, timeZone: Self.timeZone, sleep: { _ in if !restEnds { throw CancellationError() } }),
            makeID: { ids.make() },
            preferences: { .standard }
        )
    }

    var bench: Exercise {
        get throws {
            guard let bench = ExerciseLibrary.exercises.first else { throw FixtureError.emptyLibrary }
            return bench
        }
    }

    /// A stored routine of `sets` sets of 5 to 8 bench press.
    func routine(sets: Int) async throws -> Routine {
        let entry = RoutineExercise(
            id: ids.make(),
            exerciseID: try bench.id,
            targetSets: sets,
            repRange: Self.repRange
        )
        let routine = Routine(
            id: ids.make(),
            name: "Push",
            exercises: [entry],
            revision: await dependencies.revisions.next()
        )
        try await stores.save(routine)
        return routine
    }
}

/// A clock the test moves by hand.
final class MovableClock: @unchecked Sendable {  // SAFETY: `time` is only touched under `lock`
    private let lock = NSLock()
    private var time: Date

    init(_ start: Date) { time = start }

    var now: Date { lock.withLock { time } }

    func advance(by interval: TimeInterval) {
        lock.withLock { time = time.addingTimeInterval(interval) }
    }
}

enum FixtureError: Error {
    case emptyLibrary
}
