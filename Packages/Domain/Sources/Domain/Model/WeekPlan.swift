import Foundation

/// My Week, the one active plan: a routine or rest for each weekday.
public struct WeekPlan: Sendable {
    /// Every live routine in display order, planned or only saved.
    public let routines: [Routine]
    private let planned: [Weekday: Routine]

    /// The plan `days` make from live `routines`. A day whose routine isn't among them, because it
    /// was deleted, is a rest day.
    public init(routines: [Routine], days: [PlannedDay]) {
        self.routines = routines
        let byID = Dictionary(routines.map { ($0.id, $0) }) { first, _ in first }
        planned = days.reduce(into: [:]) { planned, day in
            planned[day.weekday] = day.routineID.flatMap { byID[$0] }
        }
    }

    /// The plan `store` holds.
    public static func load(from store: any RoutineStore) async throws -> Self {
        Self(routines: try await store.routines(), days: try await store.plannedDays())
    }

    /// The weekdays with a routine; empty when nothing is planned.
    public var workoutDays: Set<Weekday> { Set(planned.keys) }

    /// The routine planned for `weekday`; `nil` for rest.
    public subscript(weekday: Weekday) -> Routine? { planned[weekday] }

    /// The weekdays `routineID` is planned for; empty for a routine that is only saved.
    public func weekdays(of routineID: UUID) -> Set<Weekday> {
        Set(planned.filter { $0.value.id == routineID }.keys)
    }

    /// The routine planned for the day containing `day`; `nil` on a rest day.
    func routine(on day: Date, calendar: Calendar) -> Routine? {
        Weekday(of: day, calendar: calendar).flatMap { planned[$0] }
    }
}
