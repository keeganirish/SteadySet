import Foundation

/// One weekday of My Week. Each is its own record, so changing one day on a phone that was
/// offline can't undo a change to another day, or to the routine itself.
public struct PlannedDay: Identifiable, Hashable, Sendable, Revisioned {
    /// The weekday it plans; there is one record for each.
    public let weekday: Weekday
    /// The routine planned for it; `nil` for rest. A deleted routine also reads as rest.
    public var routineID: UUID?
    /// The ``GymProfile`` trained at every such weekday; `nil` for the default place.
    public var gymProfileID: UUID?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// The weekday, which identifies the record.
    public var id: Weekday { weekday }

    /// Plans `routineID` for every `weekday`, at `gymProfileID`.
    public init(weekday: Weekday, routineID: UUID?, gymProfileID: UUID? = nil, revision: HybridTimestamp) {
        self.weekday = weekday
        self.routineID = routineID
        self.gymProfileID = gymProfileID
        self.revision = revision
    }
}

extension PlannedDay {
    /// Records that replace all of My Week: `routines` on their weekdays and rest on the others.
    public static func week(_ routines: [Weekday: UUID], revision: HybridTimestamp) -> [Self] {
        Weekday.allCases.map { Self(weekday: $0, routineID: routines[$0], revision: revision) }
    }
}

/// What My Week held before all of it was replaced, enough to put it back.
public struct ReplacedWeek: Hashable, Sendable {
    private let days: [Weekday: PlannedDay]
    private let routines: [Routine]
    private let exercises: [Exercise]

    /// Remembers `days` as they were before `added`, and any new `exercises` it needs, was saved
    /// with a new week.
    public init(days: [PlannedDay], added: [Routine], exercises: [Exercise] = []) {
        self.days = days.reduce(into: [:]) { $0[$1.weekday] = $1 }
        routines = added
        self.exercises = exercises
    }

    /// The changes that put the week back and delete what was saved with the new one.
    public func undo(at date: Date, revision: HybridTimestamp) -> PlanChanges {
        PlanChanges(
            routines: routines.map { routine in
                var routine = routine
                (routine.deletedAt, routine.revision) = (date, revision)
                return routine
            },
            days: Weekday.allCases.map { weekday in
                // A day that was never planned was a rest day.
                var day = days[weekday] ?? PlannedDay(weekday: weekday, routineID: nil, revision: revision)
                day.revision = revision
                return day
            },
            exercises: exercises.map { exercise in
                var exercise = exercise
                (exercise.deletedAt, exercise.revision) = (date, revision)
                return exercise
            }
        )
    }
}

extension PlannedDay: Validatable {
    /// Every value is possible; an unknown routine reads as rest.
    public func validate() {}
}

/// One date trained at another place than usual, such as a hotel gym on a trip.
public struct SwitchedDay: Identifiable, Hashable, Sendable, Revisioned {
    /// The date it applies to; there is at most one record for each.
    public let day: CalendarDay
    /// The ``GymProfile`` trained at that day; `nil` once switched back.
    public var gymProfileID: UUID?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// The date, which identifies the record.
    public var id: CalendarDay { day }

    /// Moves `day` to `gymProfileID`.
    public init(day: CalendarDay, gymProfileID: UUID?, revision: HybridTimestamp) {
        self.day = day
        self.gymProfileID = gymProfileID
        self.revision = revision
    }
}

extension SwitchedDay: Validatable {
    /// Every value is possible; an unknown place reads as the usual one.
    public func validate() {}
}
