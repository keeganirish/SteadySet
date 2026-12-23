import Foundation

extension Routine {
    /// The routine of the most recent workout day before today, when that day was missed and
    /// nothing has been done since, so it can be offered today instead.
    ///
    /// Nothing is offered before the person's first workout, when the missed routine is
    /// scheduled today anyway, or for a day that wasn't a workout day under the schedule then.
    public static func missed(
        from plan: (week: WeekPlan, pastSchedules: [PastSchedule]),
        after workouts: [Workout],
        now: Date,
        calendar: Calendar
    ) -> (routine: Routine, day: Date)? {
        let finished = workouts.compactMap { $0.planDay(in: calendar) }
        let today = calendar.startOfDay(for: now)
        guard let first = finished.min() else { return nil }
        for offset in 1...Weekday.allCases.count {
            guard
                let day = calendar.date(byAdding: .day, value: -offset, to: today),
                let weekday = Weekday(of: day, calendar: calendar)
            else { continue }
            if finished.contains(where: { $0 >= day }) || first >= day { return nil }
            let planned = plan.pastSchedules.weekdays(on: day, calendar: calendar)
            guard planned?.contains(weekday) != false else { continue }
            guard let due = plan.week.original(on: day, calendar: calendar) else { continue }
            if plan.week.original(on: now, calendar: calendar)?.id == due.id { return nil }
            return (plan.week.version(of: due, at: plan.week.placeID(on: now, calendar: calendar)), day)
        }
        return nil
    }
}
