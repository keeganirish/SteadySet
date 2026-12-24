import Domain
import Foundation
import Observation

/// Moves a planned day to another place, with a version of its routine the person reviews the
/// first time that place needs one. Nothing is stored until ``save()``.
@MainActor
@Observable
public final class SwitchPlaceModel {
    /// The days a switch applies to.
    public enum Span: Sendable {
        /// Only the chosen date.
        case day
        /// The chosen date and the workout days after it in the same week.
        case restOfWeek
        /// The chosen date's weekday from now on.
        case everyWeek
    }

    /// The date being switched.
    public let day: Date
    /// The person's places, the default first.
    public private(set) var places: [GymProfile] = []
    /// Exercise names for the review.
    public private(set) var catalog = ExerciseCatalog([])
    /// Whether the day's workout already has a set or is finished, so its place is settled.
    public private(set) var isTooLate = false
    /// Versions to review before switching; empty when the place has everything or has versions
    /// already.
    public var versions: [PlaceVersion] = []
    /// The last error, until the screen shows it and clears it.
    public var failure: PlacesFailure?
    /// The chosen place.
    public private(set) var placeID: UUID?
    /// The days to switch.
    public private(set) var span = Span.day

    private let routine: Routine
    private var week = WeekPlan(routines: [], days: [])
    private let dependencies: PlacesDependencies

    /// A switch for `routine` on the date containing `day`.
    public init(_ routine: Routine, on day: Date, dependencies: PlacesDependencies) {
        self.routine = routine
        self.day = day
        self.dependencies = dependencies
    }

    /// The spans that make sense: a routine that isn't planned for the day has only that day.
    public var spans: [Span] {
        guard week.original(on: day, calendar: calendar)?.id == original.id else { return [.day] }
        return datesInWeek.count > 1 ? [.day, .restOfWeek, .everyWeek] : [.day, .everyWeek]
    }

    /// Whether there is a switch or version to save and every version has something to do.
    public var canSave: Bool {
        !isTooLate && place != nil && versions.allSatisfy(\.hasExercises)
            && (placeID != currentPlaceID || span != .day || !versions.isEmpty)
    }

    /// Reads the plan, places and exercises, keeping what was already chosen.
    public func load() async {
        do {
            week = try await WeekPlan.load(from: dependencies.stores.routines)
            places = try await dependencies.places()
            catalog = try await ExerciseCatalog.load(from: dependencies.stores.exercises)
            isTooLate = try await hasTrained()
        } catch {
            failure = .loadFailed
        }
        choose(placeID ?? currentPlaceID)
    }

    /// Chooses a place and works out the versions it needs.
    public func choose(_ placeID: UUID) {
        self.placeID = placeID
        suggestVersions()
    }

    /// Chooses the days to switch and works out the versions they need.
    public func choose(_ span: Span) {
        self.span = span
        suggestVersions()
    }

    /// Saves the versions and the switch together; returns the routine to train that day, or
    /// `nil` if nothing was saved.
    public func save() async -> Routine? {
        guard canSave, let place else { return nil }
        let revision = await dependencies.revisions.next()
        let saved = versions.map { $0.routine(makeID: dependencies.makeID, revision: revision) }
        var changes = PlanChanges(routines: saved)
        switch span {
        case .day, .restOfWeek:
            changes.switchedDays = dates.map { switched($0, to: place.id, revision: revision) }
        case .everyWeek:
            changes.days =
                Weekday(of: day, calendar: calendar).map { weekday in
                    [PlannedDay(weekday: weekday, routineID: original.id, gymProfileID: place.id, revision: revision)]
                } ?? []
            changes.switchedDays = [switched(day, to: nil, revision: revision)]
        }
        do {
            try await dependencies.stores.routines.save(changes)
        } catch {
            failure = .saveFailed
            return nil
        }
        return saved.first { $0.versionOf == original.id } ?? week.version(of: original, at: place.id)
    }
}

extension SwitchPlaceModel {
    private var calendar: Calendar { dependencies.time.calendar }

    private var place: GymProfile? { places.first { $0.id == placeID } }

    private var currentPlaceID: UUID { week.placeID(on: day, calendar: calendar) ?? GymProfile.defaultID }

    /// The routine itself when a version of it was passed in.
    private var original: Routine {
        routine.versionOf.flatMap { id in week.routines.first { $0.id == id } } ?? routine
    }

    /// The chosen date and the workout days after it until the person's week ends.
    private var datesInWeek: [Date] {
        guard let end = calendar.dateInterval(of: .weekOfYear, for: day)?.end else { return [day] }
        let later = (1..<Weekday.allCases.count).compactMap { calendar.date(byAdding: .day, value: $0, to: day) }
        return [day] + later.filter { $0 < end && week.original(on: $0, calendar: calendar) != nil }
    }

    private var dates: [Date] { span == .restOfWeek ? datesInWeek : [day] }

    private func suggestVersions() {
        guard let place, !place.isDefault else {
            versions = []
            return
        }
        let routines = [original] + dates.dropFirst().compactMap { week.original(on: $0, calendar: calendar) }
        var seen: Set<UUID> = []
        versions = routines.filter { routine in
            seen.insert(routine.id).inserted && week.version(of: routine, at: place.id).id == routine.id
        }
        .map { PlaceVersion(of: $0, at: place, in: catalog) }
        .filter { !$0.replacements.isEmpty }
    }

    private func switched(_ date: Date, to placeID: UUID?, revision: HybridTimestamp) -> SwitchedDay {
        SwitchedDay(
            day: CalendarDay(containing: date, in: calendar),
            gymProfileID: placeID,
            revision: revision
        )
    }

    /// Whether the day has a finished workout, or one in progress with a set logged.
    private func hasTrained() async throws -> Bool {
        let date = calendar.startOfDay(for: day)
        let workouts = dependencies.stores.workouts
        if try await workouts.finishedWorkouts().contains(where: { $0.planDay(in: calendar) == date }) { return true }
        guard let active = try await workouts.unfinishedWorkout() else { return false }
        return try await workouts.sets(inWorkout: active.id).contains { $0.completedAt != nil }
    }
}
