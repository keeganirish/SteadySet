import Domain
import Foundation
import Observation

/// The summary screen: the routine to do next, the streak, this week, and a missed routine
/// to make up.
@MainActor
@Observable
public final class DashboardModel {
    /// The routine to do next and the day it's due; `nil` until the person has a routine.
    public private(set) var next: NextRoutine?
    /// Where and on what date the next routine is trained; `nil` until there is a choice of places.
    public private(set) var nextPlace: (place: GymProfile, day: Date)?
    /// Days in a row of done workout days and rest days.
    public private(set) var streak = 0
    /// Each day of this week and what it came to, in the order the person's week starts.
    public private(set) var week: [(day: Date, status: PlanDay)] = []
    /// A routine whose day was missed, offered for today until done or dismissed.
    public private(set) var missed: (routine: Routine, day: Date)?
    /// The last error, until the screen shows it and clears it.
    public var failure: DashboardFailure?

    private let dependencies: DashboardDependencies

    /// A summary backed by `dependencies`.
    public init(dependencies: DashboardDependencies) {
        self.dependencies = dependencies
    }

    /// Whole days from today until the next routine is due; `nil` when it has no schedule.
    public var daysUntilNext: Int? {
        guard let day = next?.day else { return nil }
        let today = dependencies.calendar.startOfDay(for: dependencies.now())
        return dependencies.calendar.dateComponents([.day], from: today, to: day).day
    }

    /// This week's finished workouts against its workout days, for the streak ring.
    public private(set) var weekProgress = (done: 0, planned: 0)
    /// Checked-off working sets per muscle group this week, most first.
    public private(set) var muscleSets: [MuscleSets] = []

    /// Reads finished workouts and routines, then works out everything on the screen.
    public func load() async {
        let workouts: [Workout]
        let plan: WeekPlan
        let pastSchedules: [PastSchedule]
        let active: Workout?
        let now = dependencies.now()
        let calendar = dependencies.calendar
        do {
            workouts = try await dependencies.workouts.finishedWorkouts()
            plan = try await WeekPlan.load(from: dependencies.routines)
            pastSchedules = try await dependencies.routines.pastSchedules()
            active = try await dependencies.workouts.unfinishedWorkout()
            muscleSets = try await setsPerMuscle(in: workouts, weekOf: now)
        } catch {
            failure = .loadFailed
            return
        }
        let summary = DaySummary(
            plan: plan,
            pastSchedules: pastSchedules,
            workouts: workouts,
            active: active,
            now: now,
            calendar: calendar
        )
        next = summary.next
        nextPlace = Self.place(of: summary.next?.day ?? now, in: plan, calendar: calendar)
        streak = summary.streak
        week = summary.week
        weekProgress = summary.weekProgress
        missed = summary.missed?.day == dependencies.dismissedMissedDay.read() ? nil : summary.missed
    }

    private static func place(
        of day: Date,
        in plan: WeekPlan,
        calendar: Calendar
    ) -> (place: GymProfile, day: Date)? {
        plan.place(on: day, calendar: calendar).map { ($0, day) }
    }

    private func setsPerMuscle(in workouts: [Workout], weekOf now: Date) async throws -> [MuscleSets] {
        let thisWeek = workouts.filter {
            dependencies.calendar.isDate($0.startedAt, equalTo: now, toGranularity: .weekOfYear)
        }
        guard !thisWeek.isEmpty else { return [] }
        var sets: [WorkoutSet] = []
        for workout in thisWeek {
            sets += try await dependencies.workouts.sets(inWorkout: workout.id)
        }
        // Deleted exercises keep their group, so sets logged before the delete still count.
        let muscles = Dictionary(
            try await ExerciseCatalog.load(from: dependencies.exercises).all.map { ($0.id, $0.muscleGroup) }
        ) { first, _ in first }
        return MuscleSets.tally(sets, muscles: muscles)
    }

    /// Keeps the normal schedule: the missed routine isn't offered again.
    public func dismissMissed() {
        guard let day = missed?.day else { return }
        dependencies.dismissedMissedDay.write(day)
        missed = nil
    }
}
