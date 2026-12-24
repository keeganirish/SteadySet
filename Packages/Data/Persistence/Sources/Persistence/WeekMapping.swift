import Domain
import Foundation

// These records are identified by a day, not a UUID, so an unreadable one is reported as
// `storeFailed`, like a past schedule.

extension PlannedDayEntity {
    convenience init(_ day: PlannedDay) {
        self.init(weekday: day.weekday.rawValue, revision: "")
        update(from: day)
    }

    func update(from day: PlannedDay) {
        routineID = day.routineID
        gymProfileID = day.gymProfileID
        revision = day.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> PlannedDay {
        guard let weekday = Weekday(rawValue: weekday), let revision = HybridTimestamp(encoded: revision) else {
            throw .storeFailed
        }
        return PlannedDay(weekday: weekday, routineID: routineID, gymProfileID: gymProfileID, revision: revision)
    }
}

extension SwitchedDayEntity {
    convenience init(_ switched: SwitchedDay) {
        self.init(day: switched.day.encoded, revision: "")
        update(from: switched)
    }

    func update(from switched: SwitchedDay) {
        gymProfileID = switched.gymProfileID
        revision = switched.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> SwitchedDay {
        guard let day = CalendarDay(encoded: day), let revision = HybridTimestamp(encoded: revision) else {
            throw .storeFailed
        }
        return SwitchedDay(day: day, gymProfileID: gymProfileID, revision: revision)
    }
}
