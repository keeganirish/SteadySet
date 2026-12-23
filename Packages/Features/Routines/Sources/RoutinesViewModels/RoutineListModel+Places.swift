import Domain
import Foundation

extension RoutineListModel {
    /// The date a row of My Week stands for: the next `weekday`, today included.
    public func date(of weekday: Weekday, calendar: Calendar) -> Date {
        weekday.date(onOrAfter: dependencies.now(), calendar: calendar)
    }

    /// `routine` as it is trained today: its version for today's place, if it has one.
    public func versionForToday(of routine: Routine, calendar: Calendar) -> Routine {
        week.version(of: routine, at: week.placeID(on: dependencies.now(), calendar: calendar))
    }

    /// The routine now planned for `weekday` and its date, when the place that day is at lacks
    /// equipment for it and there is no version yet, so one can be reviewed.
    public func missingVersion(on weekday: Weekday, calendar: Calendar) -> (routine: Routine, day: Date)? {
        let day = date(of: weekday, calendar: calendar)
        guard let routine = week[weekday], let place = week.place(on: day, calendar: calendar), !place.isDefault,
            week.version(of: routine, at: place.id).id == routine.id,
            !PlaceVersion(of: routine, at: place, in: catalog).replacements.isEmpty
        else { return nil }
        return (routine, day)
    }
}
