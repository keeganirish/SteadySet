import Domain
import DomainTestDoubles
import Foundation

@testable import DashboardViewModels

/// A store, calendar, clock and ID sequence shared by one test.
struct DashboardFixture {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    private static let nowSeconds: TimeInterval = 1_797_422_400
    private static let monday = 2
    static let now = Date(timeIntervalSince1970: nowSeconds)

    let stores = InMemoryStores()
    let ids = SequentialIDs()
    let dismissed = DismissedDayStore()
    let calendar: Calendar
    private let revisions: RevisionClock

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try TimeZone(identifier: "UTC").orThrow()
        calendar.firstWeekday = Self.monday
        self.calendar = calendar
        revisions = RevisionClock(resuming: nil, node: ids.make(), now: { Self.now }, persist: { _ in })
    }

    var dependencies: DashboardDependencies {
        let dismissed = dismissed
        return DashboardDependencies(
            workouts: stores,
            routines: stores,
            dismissedMissedDay: .init(read: { dismissed.day }, write: { dismissed.day = $0 }),
            calendar: calendar,
            now: { Self.now }
        )
    }

    /// Saves a workout of `routine` that finished `daysAgo` days before now.
    func finishWorkout(daysAgo: Int, routine: Routine? = nil) async throws {
        let ended = try calendar.date(byAdding: .day, value: -daysAgo, to: Self.now).orThrow()
        let workout = Workout(
            id: ids.make(),
            routineID: routine?.id,
            startedAt: ended,
            endedAt: ended,
            revision: await revisions.next()
        )
        try await stores.save(workout, sets: [])
    }

    /// Saves a routine with no exercises, scheduled on `weekdays`.
    func saveRoutine(_ name: String, on weekdays: Set<Weekday> = []) async throws -> Routine {
        let routine = Routine(
            id: ids.make(),
            name: name,
            exercises: [],
            weekdays: weekdays,
            revision: await revisions.next()
        )
        try await stores.save(routine)
        return routine
    }
}

/// Stands in for the app's defaults: one remembered day, readable from any thread.
final class DismissedDayStore: @unchecked Sendable {  // SAFETY: every access to `stored` holds `lock`.
    private let lock = NSLock()
    private var stored: Date?

    var day: Date? {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }
}

enum FixtureError: Error {
    case missing
}

extension Optional {
    func orThrow() throws -> Wrapped {
        guard let self else { throw FixtureError.missing }
        return self
    }
}
