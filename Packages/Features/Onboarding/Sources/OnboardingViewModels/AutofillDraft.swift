import Domain
import Foundation

/// A week proposed from saved routines, which the person can change day by day before saving it.
public struct AutofillDraft: Sendable {
    /// What a day will hold.
    public enum Choice: Sendable {
        /// The routine Autofill picked, and whether its sets and reps suit the goal.
        case matched(Routine, fitsGoal: Bool)
        /// A saved routine the person picked instead.
        case picked(Routine)
        /// A new routine from the preset plan, saved with the week under this ID.
        case suggested(PlannedRoutine, id: UUID)
        /// No saved routine suits the day; it becomes a rest day unless the person fills it.
        case open
        /// The person chose to rest.
        case rest
    }

    /// One training day.
    public struct Day: Identifiable, Sendable {
        /// When it's done.
        public let weekday: Weekday
        /// The kind of workout the split calls for.
        public let kind: ProgramDay
        /// What it will hold.
        public internal(set) var choice: Choice

        /// The weekday, which appears once in a week.
        public var id: Weekday { weekday }
    }

    /// The training days in calendar order.
    public private(set) var days: [Day]
    /// Every saved routine, to pick from instead.
    public let routines: [Routine]
    private let profile: TrainingProfile

    /// The week Autofill proposes for `profile` from `routines`.
    init(routines: [Routine], for profile: TrainingProfile, catalog: ExerciseCatalog) {
        var equipment = profile.tier.equipment
        if profile.hasPullUpBar { equipment.insert(.pullUpBar) }
        let byID = Dictionary(routines.map { ($0.id, $0) }) { first, _ in first }
        days = WeekAutofill.week(from: routines, for: profile, equipment: equipment, catalog: catalog).map { filled in
            let match = filled.match.flatMap { match in
                byID[match.routineID].map { Choice.matched($0, fitsGoal: match.fitsGoal) }
            }
            return Day(weekday: filled.weekday, kind: filled.day, choice: match ?? .open)
        }
        self.routines = routines
        self.profile = profile
    }

    mutating func set(_ choice: Choice, on weekday: Weekday) {
        guard let index = days.firstIndex(where: { $0.weekday == weekday }) else { return }
        days[index].choice = choice
    }

    /// Fills `weekday` with the preset plan's workout for its kind of day. Two days of the same
    /// kind share one routine.
    mutating func suggest(on weekday: Weekday, makeID: () -> UUID) {
        guard let kind = days.first(where: { $0.weekday == weekday })?.kind else { return }
        let existing = days.lazy.compactMap { day -> Choice? in
            if day.kind == kind, case .suggested = day.choice { day.choice } else { nil }
        }.first
        let added = Choice.suggested(ProgramBuilder.routine(for: kind, profile, makeID: makeID), id: makeID())
        set(existing ?? added, on: weekday)
    }

    /// The week to save: new routines to create, and the routine for each day that has one.
    var plan: (added: [UUID: PlannedRoutine], week: [Weekday: UUID]) {
        days.reduce(into: ([:], [:])) { plan, day in
            switch day.choice {
            case .matched(let routine, _), .picked(let routine):
                plan.week[day.weekday] = routine.id
            case .suggested(let planned, let id):
                plan.added[id] = planned
                plan.week[day.weekday] = id
            case .open, .rest:
                break
            }
        }
    }
}
