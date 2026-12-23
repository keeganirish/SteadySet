import Domain
import Foundation
import Observation

/// Creates or edits one routine. Nothing is stored until ``save()``.
@MainActor
@Observable
public final class RoutineEditorModel: Identifiable {
    /// The routine's name as typed.
    public var name: String
    /// Exercises in the order they're performed.
    public var entries: [RoutineExercise]
    /// The days it's planned for; none leaves it off the schedule.
    public private(set) var weekdays: Set<Weekday>
    /// Exercise details for each entry.
    public private(set) var catalog = ExerciseCatalog([])
    /// The last error, until the screen shows it and clears it.
    public var failure: RoutinesFailure?

    private static let defaultSets = 3
    private static let defaultRepRange = 8...12

    private let original: Routine?
    private let originalWeekdays: Set<Weekday>
    private let dependencies: RoutinesDependencies

    init(editing routine: Routine?, on weekdays: Set<Weekday> = [], dependencies: RoutinesDependencies) {
        original = routine
        name = routine?.name ?? ""
        entries = routine?.exercises ?? []
        self.weekdays = weekdays
        originalWeekdays = weekdays
        self.dependencies = dependencies
    }

    /// Whether this creates a routine rather than changing one.
    public var isNew: Bool { original == nil }

    /// Whether anything differs from the stored routine, so a stray swipe can't throw it away.
    public var hasChanges: Bool {
        name != (original?.name ?? "") || entries != (original?.exercises ?? [])
            || weekdays != originalWeekdays
    }

    /// A routine needs a name and at least one exercise.
    public var canSave: Bool {
        !trimmedName.isEmpty && !entries.isEmpty
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Reads exercise details.
    public func load() async {
        do {
            catalog = try await ExerciseCatalog.load(from: dependencies.exercises)
        } catch {
            failure = .loadFailed
        }
    }

    /// A picker that can also create exercises.
    public func makePicker() -> ExercisePickerModel {
        ExercisePickerModel(dependencies: dependencies)
    }

    /// Appends `exercise` with three sets of 8 to 12 reps, a common starting point the person adjusts.
    public func add(_ exercise: Exercise) {
        catalog = catalog.adding(exercise)
        entries.append(
            RoutineExercise(
                id: dependencies.makeID(),
                exerciseID: exercise.id,
                targetSets: Self.defaultSets,
                repRange: Self.defaultRepRange
            )
        )
    }

    /// Adds `day` to the schedule, or takes it off if it's already there.
    public func toggle(_ day: Weekday) {
        if weekdays.remove(day) == nil { weekdays.insert(day) }
    }

    /// Removes the entries at `offsets` from the routine.
    public func removeEntries(at offsets: IndexSet) {
        entries = entries.enumerated().filter { !offsets.contains($0.offset) }.map(\.element)
    }

    /// Moves the entries at `source` to before `destination`, as a list reorder reports it.
    public func moveEntries(from source: IndexSet, to destination: Int) {
        let moving = source.map { entries[$0] }
        removeEntries(at: source)
        let index = destination - source.count { $0 < destination }
        entries.insert(contentsOf: moving, at: index)
    }

    /// The rest that will run after each set of `entry`.
    public func rest(of entry: RoutineExercise) -> Duration {
        entry.rest(for: catalog[entry.exerciseID], default: dependencies.preferences().rest)
    }

    /// The unit `entry`'s starting weight is typed in.
    public func unit(of entry: RoutineExercise) -> WeightUnit {
        catalog[entry.exerciseID]?.weightUnit ?? dependencies.preferences().unit
    }

    /// Sets the weight an entry starts from, typed in its unit, or clears it with `nil` for
    /// an exercise whose weight the person doesn't know yet.
    public func setStartingWeight(_ value: Double?, for entryID: UUID) {
        guard let index = entries.firstIndex(where: { $0.id == entryID }) else { return }
        guard let value else {
            entries[index].targetWeight = nil
            return
        }
        guard let weight = Weight(value, unit(of: entries[index])) else {
            failure = .invalidValue
            return
        }
        entries[index].targetWeight = weight
    }

    /// Lengthens or shortens one entry's rest by one step, within the allowed range.
    public func adjustRest(of entryID: UUID, longer: Bool) {
        guard let index = entries.firstIndex(where: { $0.id == entryID }) else { return }
        let step = longer ? RoutineExercise.restAdjustment : .zero - RoutineExercise.restAdjustment
        let range = RoutineExercise.restRange
        entries[index].rest = min(max(rest(of: entries[index]) + step, range.lowerBound), range.upperBound)
    }

    /// Validates and stores the routine; returns whether it was saved.
    public func save() async -> Bool {
        guard canSave else { return false }
        let revision = await dependencies.revisions.next()
        var routine =
            original ?? Routine(id: dependencies.makeID(), name: trimmedName, exercises: [], revision: revision)
        routine.name = trimmedName
        routine.exercises = entries
        routine.revision = revision
        // Only the days that changed, so a day another routine has since taken stays with it.
        let days = weekdays.symmetricDifference(originalWeekdays).map { day in
            PlannedDay(weekday: day, routineID: weekdays.contains(day) ? routine.id : nil, revision: revision)
        }
        do {
            try await dependencies.routines.save([routine], days: days)
            return true
        } catch {
            failure = .saveFailed
            return false
        }
    }
}
