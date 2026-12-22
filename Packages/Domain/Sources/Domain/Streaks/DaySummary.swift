import Foundation

/// What the summary screen and the widgets show at one moment: the routine due next, the
/// streak, and the week around it.
public struct DaySummary: Sendable {
    /// The routine to do next and the day it's due; `nil` until the person has a routine.
    public let next: NextRoutine?
    /// Days in a row of done workout days and rest days.
    public let streak: Int
    /// Each day of the week, in the order the person's week starts.
    public let week: [(day: Date, status: PlanDay)]

    /// The summary as of `now`, from the person's routines, finished workouts and the `active`
    /// one in progress, if any.
    public init(routines: [Routine], workouts: [Workout], active: Workout?, now: Date, calendar: Calendar) {
        let plan = DailyStreak(routines: routines, workouts: workouts, active: active, calendar: calendar)
        next = Routine.next(from: routines, after: workouts, now: now, calendar: calendar)
        streak = plan.count(now: now)
        week = plan.week(containing: now)
    }

    /// The week's finished workouts against its workout days, for the streak ring. A workout on
    /// a rest day counts as both, so the ring can fill but never overflow.
    public var weekProgress: (done: Int, planned: Int) {
        let done = week.filter { $0.status == .trained }.count
        let open = week.filter { [.missed, .due, .planned].contains($0.status) }.count
        return (done, done + open)
    }
}
