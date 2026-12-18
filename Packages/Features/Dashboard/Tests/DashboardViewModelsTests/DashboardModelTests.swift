import Domain
import Foundation
import Testing

@testable import DashboardViewModels

@MainActor
struct DashboardModelTests {
    @Test("A fresh install shows empty weeks, no streak, and the default target")
    func emptyState() async throws {
        let fixture = try DashboardFixture()
        let model = DashboardModel(dependencies: fixture.dependencies)

        await model.load()

        #expect(model.weeks.count == DashboardModel.weeksShown)
        #expect(model.weeks.allSatisfy { week in week.days.allSatisfy { !$0.trained } })
        #expect(model.streak.weeks == 0)
        #expect(model.weeklyTarget == UserProfile.defaultWeeklyTarget)
        #expect(model.next == nil)
    }

    @Test("Finished workouts fill the calendar and build the streak")
    func streakFromWorkouts() async throws {
        let fixture = try DashboardFixture()
        // Last week (7–13 Dec): Monday, Wednesday, Friday. This week: Monday.
        for daysAgo in [9, 7, 5, 2] {
            try await fixture.finishWorkout(daysAgo: daysAgo)
        }
        let model = DashboardModel(dependencies: fixture.dependencies)

        await model.load()

        #expect(model.streak == StreakSummary(weeks: 1, daysThisWeek: 1, targetThisWeek: 3))
        #expect(model.weeks.suffix(2).map(\.outcome) == [.met, .inProgress])
    }

    @Test("The next routine is the one trained longest ago")
    func suggestsNextRoutine() async throws {
        let fixture = try DashboardFixture()
        let push = try await fixture.saveRoutine("Push")
        let pull = try await fixture.saveRoutine("Pull")
        try await fixture.finishWorkout(daysAgo: 3, routine: push)
        try await fixture.finishWorkout(daysAgo: 1, routine: pull)
        let model = DashboardModel(dependencies: fixture.dependencies)

        await model.load()

        #expect(model.next?.routine.id == push.id)
        #expect(model.daysUntilNext == nil)
    }

    @Test("A scheduled routine is suggested with the days until it's due")
    func suggestsScheduledRoutine() async throws {
        let fixture = try DashboardFixture()
        let inTwoDays = try #require(fixture.calendar.date(byAdding: .day, value: 2, to: DashboardFixture.now))
        let weekday = try #require(Weekday(rawValue: fixture.calendar.component(.weekday, from: inTwoDays)))
        _ = try await fixture.saveRoutine("Push")
        let legs = try await fixture.saveRoutine("Legs", on: [weekday])
        let model = DashboardModel(dependencies: fixture.dependencies)

        await model.load()

        #expect(model.next?.routine.id == legs.id)
        #expect(model.daysUntilNext == 2)
    }

    @Test("Changing the target saves a profile and recounts the streak")
    func changeTarget() async throws {
        let fixture = try DashboardFixture()
        for daysAgo in [9, 7] {
            try await fixture.finishWorkout(daysAgo: daysAgo)
        }
        let model = DashboardModel(dependencies: fixture.dependencies)
        await model.load()
        #expect(model.streak.weeks == 0)

        await model.setWeeklyTarget(2)

        #expect(model.weeklyTarget == 2)
        #expect(model.streak.weeks == 1)
        #expect(await fixture.stores.profile()?.weeklyTarget == 2)
    }

    @Test("A target that can't be saved is reported and not applied")
    func saveFailure() async throws {
        let fixture = try DashboardFixture()
        await fixture.stores.setFailsWrites(true)
        let model = DashboardModel(dependencies: fixture.dependencies)
        await model.load()

        await model.setWeeklyTarget(5)

        #expect(model.failure == .saveFailed)
        #expect(model.weeklyTarget == UserProfile.defaultWeeklyTarget)
    }
}
