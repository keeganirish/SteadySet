import Foundation

extension Routine {
    /// The routine of the most recent workout day before today, when that day was missed and
    /// nothing has been done since, so it can be offered today instead.
    ///
    /// Nothing is offered before the person's first workout, when the missed routine is
    /// scheduled today anyway, or for a day that wasn't a workout day under the schedule then.
    public static func missed(
        from plan: (routines: [Routine], pastSchedules: [PastSchedule]),
        after workouts: [Workout],
        now: Date,
        calendar: Calendar
    ) -> (routine: Routine, day: Date)? {
        let finished = workouts.compactMap { $0.planDay(in: calendar) }
        let today = calendar.startOfDay(for: now)
        guard let first = finished.min(), let todayWeekday = Weekday(rawValue: calendar.component(.weekday, from: now))
        else { return nil }
        for offset in 1...Weekday.allCases.count {
            guard
                let day = calendar.date(byAdding: .day, value: -offset, to: today),
                let weekday = Weekday(rawValue: calendar.component(.weekday, from: day))
            else { continue }
            if finished.contains(where: { $0 >= day }) || first >= day { return nil }
            let planned = plan.pastSchedules.weekdays(on: day, calendar: calendar)
            guard planned?.contains(weekday) != false else { continue }
            guard let due = plan.routines.first(where: { $0.weekdays.contains(weekday) }) else { continue }
            return due.weekdays.contains(todayWeekday) ? nil : (due, day)
        }
        return nil
    }
}
