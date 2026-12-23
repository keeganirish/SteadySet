import Foundation

/// My Week, the one active plan: a routine or rest for each weekday, and where each is trained.
///
/// A routine's versions for other places never appear beside it. They stand in for it on days
/// trained at their place.
public struct WeekPlan: Sendable {
    /// Every live routine in display order, planned or only saved, without versions.
    public let routines: [Routine]
    /// Every live place, the default first, then by name; empty until the person adds one.
    public let places: [GymProfile]
    private let planned: [Weekday: PlannedDay]
    private let switched: [CalendarDay: UUID]
    private let byID: [UUID: Routine]
    /// Versions by the routine they belong to, then by place.
    private let versions: [UUID: [UUID: Routine]]

    /// The plan `days` make from live `routines`. A day whose routine isn't among them, because it
    /// was deleted, is a rest day; a day or version at a place that isn't is ignored.
    public init(
        routines: [Routine],
        days: [PlannedDay],
        switchedDays: [SwitchedDay] = [],
        places: [GymProfile] = []
    ) {
        let originals = routines.filter { $0.versionOf == nil }
        let byID = Dictionary(originals.map { ($0.id, $0) }) { first, _ in first }
        let placeIDs = Set(places.map(\.id))
        self.routines = originals
        self.places = places.filter(\.isDefault) + places.filter { !$0.isDefault }
        self.byID = byID
        planned = days.reduce(into: [:]) { planned, day in
            planned[day.weekday] = day.routineID.flatMap { byID[$0] } == nil ? nil : day
        }
        switched = switchedDays.reduce(into: [:]) { switched, day in
            switched[day.day] = day.gymProfileID.flatMap { placeIDs.contains($0) ? $0 : nil }
        }
        versions = routines.reduce(into: [:]) { versions, routine in
            guard let original = routine.versionOf, let place = routine.gymProfileID, placeIDs.contains(place) else {
                return
            }
            versions[original, default: [:]][place] = routine
        }
    }

    /// The plan `store` holds.
    public static func load(from store: any RoutineStore) async throws -> Self {
        Self(
            routines: try await store.routines(),
            days: try await store.plannedDays(),
            switchedDays: try await store.switchedDays(),
            places: try await store.places()
        )
    }

    /// The weekdays with a routine; empty when nothing is planned.
    public var workoutDays: Set<Weekday> { Set(planned.keys) }

    /// The routine planned for `weekday`; `nil` for rest.
    public subscript(weekday: Weekday) -> Routine? {
        planned[weekday]?.routineID.flatMap { byID[$0] }
    }

    /// The weekdays `routineID` is planned for; empty for a routine that is only saved.
    public func weekdays(of routineID: UUID) -> Set<Weekday> {
        Set(planned.filter { $0.value.routineID == routineID }.keys)
    }

    /// The place `weekday` is trained at every week; `nil` for the default place.
    public func placeID(every weekday: Weekday) -> UUID? {
        planned[weekday]?.gymProfileID.flatMap { id in places.contains { $0.id == id } ? id : nil }
    }

    /// The place for the day containing `day`: what that date was switched to, else its weekday's.
    /// `nil` is the default place.
    public func placeID(on day: Date, calendar: Calendar) -> UUID? {
        switched[CalendarDay(containing: day, in: calendar)]
            ?? Weekday(of: day, calendar: calendar).flatMap { placeID(every: $0) }
    }

    /// Where the day containing `day` is trained; `nil` until there is a choice of places.
    public func place(on day: Date, calendar: Calendar) -> GymProfile? {
        guard places.count > 1 else { return nil }
        let id = placeID(on: day, calendar: calendar) ?? GymProfile.defaultID
        return places.first { $0.id == id }
    }

    /// The versions of `routineID` in the order of ``places``.
    public func versions(of routineID: UUID) -> [Routine] {
        places.compactMap { versions[routineID]?[$0.id] }
    }

    /// The routine and its versions, each with its place, the default first; empty when it has none.
    public func variants(of routine: Routine) -> [(place: GymProfile, routine: Routine)] {
        guard versions[routine.id]?.isEmpty == false else { return [] }
        return places.compactMap { place in
            place.isDefault ? (place, routine) : versions[routine.id]?[place.id].map { (place, $0) }
        }
    }

    /// `routine` as it is trained at `placeID`: its version for that place, else itself.
    public func version(of routine: Routine, at placeID: UUID?) -> Routine {
        placeID.flatMap { versions[routine.id]?[$0] } ?? routine
    }

    /// The routine or version to train on the day containing `day`; `nil` on a rest day.
    public func routine(on day: Date, calendar: Calendar) -> Routine? {
        original(on: day, calendar: calendar).map { version(of: $0, at: placeID(on: day, calendar: calendar)) }
    }

    /// The routine planned for the day containing `day`, wherever it is trained.
    public func original(on day: Date, calendar: Calendar) -> Routine? {
        Weekday(of: day, calendar: calendar).flatMap { self[$0] }
    }
}

extension WeekPlan {
    /// When each routine was last finished, at any place, by routine; one never done has no entry.
    public func lastTrained(in workouts: [Workout]) -> [UUID: Date] {
        var lastTrained: [UUID: Date] = [:]
        for workout in workouts {
            guard let routineID = workout.routineID.map(originalID), let endedAt = workout.endedAt else { continue }
            lastTrained[routineID] = max(lastTrained[routineID] ?? endedAt, endedAt)
        }
        return lastTrained
    }

    /// The routine that `routineID` is a version of, else `routineID` itself.
    func originalID(_ routineID: UUID) -> UUID {
        versions.first { $0.value.values.contains { $0.id == routineID } }?.key ?? routineID
    }
}
