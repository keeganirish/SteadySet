import Foundation

/// A suggested week made from a friend's routines, for the person to adjust and confirm.
///
/// The person's own training days are kept, because those fit their life, and the friend's
/// order of routines is kept.
public struct WeekPlacement: Equatable, Sendable {
    /// The routine for each training day; days left out are rest.
    public let days: [Weekday: UUID]
    /// The other way to settle a different number of days, if the numbers differ: with more
    /// routines than days, only the first ones on the days kept; with fewer, the current
    /// routines stay on the days left over.
    public let alternative: [Weekday: UUID]?

    /// Places `received` in a week that now holds `current`. Routines the friend has on no day
    /// are left out, unless none has one.
    public init(_ received: [ReceivedRoutine], replacing current: [Weekday: UUID]) {
        let friendDays = Set(received.flatMap(\.weekdays))
        let sessions =
            friendDays.isEmpty
            ? Array(received.map(\.routine.id).prefix(Weekday.allCases.count))
            : Weekday.mondayFirst.compactMap { day in received.first { $0.weekdays.contains(day) }?.routine.id }
        let ownDays = Set(current.keys)

        if sessions.count > ownDays.count {
            let added = friendDays.isEmpty ? Set(Weekday.allCases) : friendDays
            let widened = Weekday.bestSpaced(sessions.count, keeping: ownDays, from: ownDays.union(added))
            days = Self.assign(sessions, to: widened)
            alternative = ownDays.isEmpty ? nil : Self.assign(sessions, to: ownDays)
        } else if sessions.count < ownDays.count {
            let shared = ownDays.intersection(friendDays)
            days = Self.assign(sessions, to: Weekday.bestSpaced(sessions.count, keeping: shared, from: ownDays))
            alternative = current.merging(days) { _, new in new }
        } else {
            days = Self.assign(sessions, to: ownDays)
            alternative = nil
        }
    }

    private static func assign(_ sessions: [UUID], to days: Set<Weekday>) -> [Weekday: UUID] {
        let ordered = Weekday.mondayFirst.filter(days.contains)
        return Dictionary(uniqueKeysWithValues: zip(ordered, sessions))
    }
}

extension Weekday {
    /// The order My Week lists days in.
    public static let mondayFirst: [Self] = [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]

    /// The `count` days of `allowed` that include `kept` and spread rest most evenly over the
    /// week, the earliest such days when several do.
    static func bestSpaced(_ count: Int, keeping kept: Set<Self>, from allowed: Set<Self>) -> Set<Self> {
        let choices = mondayFirst.filter(allowed.contains).reduce(into: [[Self]]([[]])) { choices, day in
            // Taking the day comes before skipping it, so `min` below meets earlier days first.
            choices = choices.flatMap { kept.contains(day) ? [$0 + [day]] : [$0 + [day], $0] }
        }
        let fitting = choices.filter { $0.count == count }
        return Set(fitting.min { unevenness(of: $0) < unevenness(of: $1) } ?? [])
    }

    /// Sum of the squared gaps between consecutive `days` around the week; lowest when equal.
    private static func unevenness(of days: [Self]) -> Int {
        let positions = days.compactMap(mondayFirst.firstIndex)
        guard let first = positions.first else { return 0 }
        let following = positions.dropFirst() + [first + mondayFirst.count]
        return zip(positions, following).reduce(into: 0) { $0 += ($1.1 - $1.0) * ($1.1 - $1.0) }
    }
}

extension Routine {
    /// The routine in `candidates` that trains the most similar muscles, for suggesting which day
    /// a friend's workout should replace. `nil` when none shares at least half of the planned sets.
    public func closestMatch(among candidates: [Routine], in catalog: ExerciseCatalog) -> Routine? {
        let sets = plannedSets(in: catalog)
        let scored = candidates.map { (routine: $0, score: sets.overlap(with: $0.plannedSets(in: catalog))) }
        guard let best = scored.max(by: { $0.score < $1.score }), best.score >= Self.closeOverlap
        else { return nil }
        return best.routine
    }

    private static let closeOverlap = 0.5

    private func plannedSets(in catalog: ExerciseCatalog) -> [MuscleGroup: Int] {
        exercises.reduce(into: [:]) { sets, entry in
            guard let muscle = catalog[entry.exerciseID]?.muscleGroup else { return }
            sets[muscle, default: 0] += entry.targetSets
        }
    }
}

extension [MuscleGroup: Int] {
    /// Sets both have in common as a share of all sets, from 0 to 1.
    func overlap(with other: Self) -> Double {
        let common = reduce(into: 0) { $0 += Swift.min($1.value, other[$1.key] ?? 0) }
        let all = merging(other) { Swift.max($0, $1) }.values.reduce(0, +)
        return all == 0 ? 0 : Double(common) / Double(all)
    }
}
