import Domain
import DomainTestDoubles
import Foundation

@testable import DashboardViewModels

/// A store, calendar, clock and ID sequence shared by one test.
struct DashboardFixture {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    private static let nowSeconds: TimeInterval = 1_797_422_400
    private static let monday = 2
    private static let reps = 5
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
            stores: .init(workouts: stores, routines: stores, exercises: stores),
            dismissedMissedDay: .init(read: { dismissed.day }, write: { dismissed.day = $0 }),
            calendar: calendar,
            now: { Self.now }
        )
    }

    /// Saves a workout of `routine` that finished `daysAgo` days before now, with `sets`
    /// checked-off sets of `exercise`.
    func finishWorkout(
        daysAgo: Int,
        routine: Routine? = nil,
        sets: Int = 0,
        of exercise: Exercise? = nil
    ) async throws {
        let ended = try calendar.date(byAdding: .day, value: -daysAgo, to: Self.now).orThrow()
        let workout = Workout(
            id: ids.make(),
            routineID: routine?.id,
            startedAt: ended,
            endedAt: ended,
            revision: await revisions.next()
        )
        var logged: [WorkoutSet] = []
        if let exercise {
            // The store holds only the person's own exercises; built-ins come from the library.
            if !ExerciseLibrary.contains(exercise.id) { try await stores.save(exercise) }
            for position in 0..<sets {
                logged.append(try await set(of: exercise, at: position, in: workout))
            }
        }
        try await stores.save(workout, sets: logged)
    }

    private func set(of exercise: Exercise, at position: Int, in workout: Workout) async throws -> WorkoutSet {
        WorkoutSet(
            id: ids.make(),
            workoutID: workout.id,
            exerciseID: exercise.id,
            position: position,
            reps: Self.reps,
            weight: .zero,
            completedAt: workout.startedAt,
            revision: await revisions.next()
        )
    }

    /// Adds a gym and a hotel, and moves today to the hotel.
    func switchTodayToHotel() async throws {
        let revision = await revisions.next()
        let gym = GymProfile.standard(named: "Gym", for: nil, revision: revision)
        let hotel = GymProfile(id: ids.make(), name: "Hotel", equipment: [], revision: revision)
        let today = CalendarDay(containing: Self.now, in: calendar)
        let switched = SwitchedDay(day: today, gymProfileID: hotel.id, revision: revision)
        try await stores.save(PlanChanges(switchedDays: [switched], places: [gym, hotel]))
    }

    /// Saves a routine with no exercises, planned for `weekdays`.
    func saveRoutine(_ name: String, on weekdays: Set<Weekday> = []) async throws -> Routine {
        let revision = await revisions.next()
        let routine = Routine(id: ids.make(), name: name, exercises: [], revision: revision)
        let days = weekdays.map { PlannedDay(weekday: $0, routineID: routine.id, revision: revision) }
        try await stores.save([routine], days: days)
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
