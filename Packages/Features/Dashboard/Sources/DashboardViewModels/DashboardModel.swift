import Domain
import Foundation
import Observation

/// The dashboard: recent weeks on a calendar, the streak, and the routine to do next.
@MainActor
@Observable
public final class DashboardModel {
    /// Weeks on the calendar, including this one.
    public static let weeksShown = 5

    /// Recent weeks, oldest first.
    public private(set) var weeks: [StreakWeek] = []
    /// The streak and this week's progress.
    public private(set) var streak = StreakSummary(weeks: 0, daysThisWeek: 0, targetThisWeek: 0)
    /// The suggested next routine and its scheduled day; `nil` until the person has a routine.
    public private(set) var next: NextRoutine?
    /// Workouts per week the streak measures against.
    public private(set) var weeklyTarget = UserProfile.defaultWeeklyTarget
    /// The last error, until the screen shows it and clears it.
    public var failure: DashboardFailure?

    private var profile: UserProfile?
    private var workoutDates: [Date] = []
    private let dependencies: DashboardDependencies

    /// A dashboard backed by `dependencies`.
    public init(dependencies: DashboardDependencies) {
        self.dependencies = dependencies
    }

    /// Reads finished workouts, routines and the profile, then works out the streak.
    public func load() async {
        do {
            let finished = try await dependencies.workouts.finishedWorkouts()
            let routines = try await dependencies.routines.routines()
            profile = try await dependencies.profiles.profile()
            weeklyTarget = profile?.weeklyTarget ?? UserProfile.defaultWeeklyTarget
            workoutDates = finished.compactMap(\.endedAt)
            next = Routine.next(
                from: routines,
                after: finished,
                now: dependencies.now(),
                calendar: dependencies.calendar
            )
            updateStreak()
        } catch {
            failure = .loadFailed
        }
    }

    /// Whole days from today until the next routine's scheduled day; `nil` when it has no schedule.
    public var daysUntilNext: Int? {
        guard let day = next?.day else { return nil }
        let today = dependencies.calendar.startOfDay(for: dependencies.now())
        return dependencies.calendar.dateComponents([.day], from: today, to: day).day
    }

    /// Saves a new weekly target, creating the profile the first time.
    public func setWeeklyTarget(_ target: Int) async {
        guard target != weeklyTarget else { return }
        let revision = await dependencies.revisions.next()
        var changed = profile ?? newProfile(weeklyTarget: target, revision: revision)
        changed.weeklyTarget = target
        changed.revision = revision
        do {
            try await dependencies.profiles.save(changed)
        } catch {
            failure = .saveFailed
            return
        }
        profile = changed
        weeklyTarget = target
        updateStreak()
    }

    private func newProfile(weeklyTarget: Int, revision: HybridTimestamp) -> UserProfile {
        UserProfile(
            id: dependencies.makeID(),
            weightUnit: dependencies.unit,
            weeklyTarget: weeklyTarget,
            revision: revision
        )
    }

    private func updateStreak() {
        let history = StreakHistory(weeklyTarget: weeklyTarget, workouts: workoutDates)
        let counter = WeeklyStreak(calendar: dependencies.calendar)
        let now = dependencies.now()
        streak = counter.summary(of: history, now: now)
        weeks = counter.weeks(of: history, now: now, count: Self.weeksShown)
    }
}
