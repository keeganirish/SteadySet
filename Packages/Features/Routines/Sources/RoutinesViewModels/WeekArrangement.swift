import Domain
import Foundation

/// My Week as it would be with a friend's workouts in it, for the person to adjust before saving.
public struct WeekArrangement: Hashable, Sendable {
    /// The other way to settle a week with a different number of workouts.
    public enum Alternative: Hashable, Sendable {
        /// Keeps this many workout days and saves the friend's remaining workouts without a day.
        case keepDayCount(Int)
        /// Keeps the current workouts on the days the friend's don't fill.
        case keepOtherDays
    }

    /// The routine each day would have; days left out are rest.
    public private(set) var days: [Weekday: UUID]
    /// The other way to fill the week, if there is one.
    public let alternative: Alternative?
    /// Whether the week is filled the other way. Changing it starts over from that suggestion.
    public var usesAlternative = false {
        didSet { days = usesAlternative ? alternativeDays : suggestedDays }
    }

    private let current: [Weekday: UUID]
    private let suggestedDays: [Weekday: UUID]
    private let alternativeDays: [Weekday: UUID]

    /// Replaces all of `current` with `received`, on the person's own days where possible.
    init(replacing current: [Weekday: UUID], with received: [ReceivedRoutine]) {
        let placement = WeekPlacement(received, replacing: current)
        self.current = current
        suggestedDays = placement.days
        alternativeDays = placement.alternative ?? placement.days
        alternative = placement.alternative.map { _ in
            placement.days.count > current.count ? .keepDayCount(current.count) : .keepOtherDays
        }
        days = suggestedDays
    }

    /// Puts each of `received` in place of the workout in `week` that trains the most similar
    /// muscles. One without a close match gets no day, so the person picks it.
    init(adding received: [ReceivedRoutine], to week: WeekPlan, in catalog: ExerciseCatalog) {
        var days = week.routineIDs
        let receivedIDs = Set(received.map(\.routine.id))
        var open = Weekday.mondayFirst.filter { days[$0].map(receivedIDs.contains) == false }
        for routine in received.map(\.routine) where !days.values.contains(routine.id) {
            let match = routine.closestMatch(among: open.compactMap { week[$0] }, in: catalog)
            guard let match, let day = open.first(where: { days[$0] == match.id }) else { continue }
            days[day] = routine.id
            open.removeAll { $0 == day }
        }
        current = week.routineIDs
        suggestedDays = days
        alternativeDays = days
        alternative = nil
        self.days = days
    }

    /// Whether saving would change My Week.
    public var hasChanges: Bool { days != current }

    /// Workout days each week, now and after saving.
    public var dayCounts: (before: Int, after: Int) { (current.count, days.count) }

    /// Whether `weekday` would hold something else than now.
    public func changes(_ weekday: Weekday) -> Bool { days[weekday] != current[weekday] }

    /// Gives `weekday` another routine, or rest when `nil`.
    public mutating func set(_ routineID: UUID?, on weekday: Weekday) {
        days[weekday] = routineID
    }
}

extension WeekPlan {
    /// The routine of each workout day.
    var routineIDs: [Weekday: UUID] {
        workoutDays.reduce(into: [:]) { $0[$1] = self[$1]?.id }
    }
}
