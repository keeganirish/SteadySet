import Foundation

/// One weekday of My Week. Each is its own record, so changing one day on a phone that was
/// offline can't undo a change to another day, or to the routine itself.
public struct PlannedDay: Identifiable, Hashable, Sendable, Revisioned {
    /// The weekday it plans; there is one record for each.
    public let weekday: Weekday
    /// The routine planned for it; `nil` for rest. A deleted routine also reads as rest.
    public var routineID: UUID?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// The weekday, which identifies the record.
    public var id: Weekday { weekday }

    /// Plans `routineID` for every `weekday`.
    public init(weekday: Weekday, routineID: UUID?, revision: HybridTimestamp) {
        self.weekday = weekday
        self.routineID = routineID
        self.revision = revision
    }
}

extension PlannedDay {
    /// Records that replace all of My Week: `routines` on their weekdays and rest on the others.
    public static func week(_ routines: [Weekday: UUID], revision: HybridTimestamp) -> [Self] {
        Weekday.allCases.map { Self(weekday: $0, routineID: routines[$0], revision: revision) }
    }
}
