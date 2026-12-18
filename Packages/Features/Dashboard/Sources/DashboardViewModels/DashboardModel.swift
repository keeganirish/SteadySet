import Domain
import Foundation
import Observation

/// The summary screen: the routine to do next, the streak, this week, and a missed routine
/// to make up.
@MainActor
@Observable
public final class DashboardModel {
    /// The routine to do next and the day it's due; `nil` until the person has a routine.
    public private(set) var next: NextRoutine?
    /// Days in a row of done workout days and rest days.
    public private(set) var streak = 0
    /// Each day of this week and what it came to, in the order the person's week starts.
    public private(set) var week: [(day: Date, status: PlanDay)] = []
    /// A routine whose day was missed, offered for today until done or dismissed.
    public private(set) var missed: (routine: Routine, day: Date)?
    /// The last error, until the screen shows it and clears it.
    public var failure: DashboardFailure?

    private let dependencies: DashboardDependencies

    /// A summary backed by `dependencies`.
    public init(dependencies: DashboardDependencies) {
        self.dependencies = dependencies
    }

    /// Whole days from today until the next routine is due; `nil` when it has no schedule.
    public var daysUntilNext: Int? {
        guard let day = next?.day else { return nil }
        let today = dependencies.calendar.startOfDay(for: dependencies.now())
        return dependencies.calendar.dateComponents([.day], from: today, to: day).day
    }

    /// This week's finished workouts against its workout days, for the streak ring.
    public private(set) var weekProgress = (done: 0, planned: 0)

    /// Reads finished workouts and routines, then works out everything on the screen.
    public func load() async {
        let workouts: [Workout]
        let routines: [Routine]
        do {
            workouts = try await dependencies.workouts.finishedWorkouts()
            routines = try await dependencies.routines.routines()
        } catch {
            failure = .loadFailed
            return
        }
        let now = dependencies.now()
        let calendar = dependencies.calendar
        let summary = DaySummary(routines: routines, workouts: workouts, now: now, calendar: calendar)
        next = summary.next
        streak = summary.streak
        week = summary.week
        weekProgress = summary.weekProgress
        let offer = Routine.missed(from: routines, after: workouts, now: now, calendar: calendar)
        missed = offer?.day == dependencies.dismissedMissedDay.read() ? nil : offer
    }

    /// Keeps the normal schedule: the missed routine isn't offered again.
    public func dismissMissed() {
        guard let day = missed?.day else { return }
        dependencies.dismissedMissedDay.write(day)
        missed = nil
    }
}
