import Domain
import Foundation
import Observation

/// Chooses routines to send to a friend and makes the link that carries them.
@MainActor
@Observable
public final class ShareRoutinesModel: Identifiable {
    /// A routine the person can send, with everything the link would say about it.
    public struct Choice: Identifiable, Sendable {
        /// The routine as a friend would get it.
        public let shared: SharedRoutine
        /// Exercise names in order, shown because a name can give away an injury or a condition.
        public let exerciseNames: [String]
        /// The routine's ID, which is never sent.
        public let id: UUID
    }

    /// Routines on My Week, in the order of their first day.
    public let planned: [Choice]
    /// Routines on no day, by name.
    public let saved: [Choice]
    /// The routines the link carries.
    public private(set) var selection: Set<UUID>

    private let link: SharedWorkoutLink

    /// Offers the routines of `week` with only `routine` chosen or, when `nil`, every planned one.
    init(week: WeekPlan, catalog: ExerciseCatalog, only routine: Routine?, link: SharedWorkoutLink) {
        // A version belongs to one of the person's places, and a routine without exercises has nothing to send.
        let choices = week.routines.filter { $0.versionOf == nil && !$0.exercises.isEmpty }.map { routine in
            Choice(
                shared: SharedRoutine(routine, on: week.weekdays(of: routine.id), in: catalog),
                exerciseNames: routine.exercises.compactMap { catalog[$0.exerciseID]?.name },
                id: routine.id
            )
        }
        planned = Weekday.mondayFirst.reduce(into: []) { planned, day in
            guard let choice = choices.first(where: { $0.shared.weekdays.contains(day) }) else { return }
            if !planned.contains(where: { $0.id == choice.id }) { planned.append(choice) }
        }
        saved = choices.filter(\.shared.weekdays.isEmpty)
        selection = routine.map { [$0.id] } ?? Set(planned.map(\.id))
        self.link = link
    }

    /// The link for the chosen routines, or why there is none. `nil` while nothing is chosen.
    public var result: Result<URL, WorkoutLinkError>? {
        let chosen = (planned + saved).filter { selection.contains($0.id) }.map(\.shared)
        guard !chosen.isEmpty else { return nil }
        return Result { () throws(WorkoutLinkError) in try link.url(for: SharedWorkouts(routines: chosen)) }
    }

    /// Adds the routine with `id` to the link, or takes it out.
    public func toggle(_ id: UUID) {
        selection.formSymmetricDifference([id])
    }
}
