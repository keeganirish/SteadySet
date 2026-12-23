import Domain
import Foundation
import Testing

@testable import DashboardViewModels

@MainActor
struct DashboardModelTests {
    @Test("A new install has no routine, no streak, and a week of plain days")
    func emptyState() async throws {
        let fixture = try DashboardFixture()
        let model = DashboardModel(dependencies: fixture.dependencies)

        await model.load()

        #expect(model.next == nil)
        #expect(model.streak == 0)
        #expect(model.week.count == 7)
        #expect(model.missed == nil)
    }

    @Test("Today's scheduled routine is next, with the streak and week from the plan")
    func scheduledToday() async throws {
        let fixture = try DashboardFixture()
        let push = try await fixture.saveRoutine("Push", on: [.monday, .wednesday, .friday])
        try await fixture.finishWorkout(daysAgo: 2, routine: push)
        let model = DashboardModel(dependencies: fixture.dependencies)

        await model.load()

        #expect(model.next?.routine.id == push.id)
        #expect(model.daysUntilNext == 0)
        // Monday done, Tuesday rest; Wednesday is due and doesn't count yet.
        #expect(model.streak == 2)
        #expect(model.week.map(\.status) == [.trained, .rest, .due, .rest, .planned, .rest, .rest])
    }

    @Test("The next routine shows its place once there is a choice of places")
    func nextPlace() async throws {
        let fixture = try DashboardFixture()
        _ = try await fixture.saveRoutine("Push", on: [.wednesday])
        let model = DashboardModel(dependencies: fixture.dependencies)
        await model.load()
        #expect(model.nextPlace == nil)

        try await fixture.switchTodayToHotel()
        await model.load()

        #expect(model.nextPlace?.place.name == "Hotel")
        #expect(model.nextPlace?.day == fixture.calendar.startOfDay(for: DashboardFixture.now))
    }

    @Test("A missed day is offered until dismissed, and stays dismissed on reload")
    func missedOffer() async throws {
        let fixture = try DashboardFixture()
        let legs = try await fixture.saveRoutine("Legs", on: [.monday])
        try await fixture.finishWorkout(daysAgo: 7, routine: legs)
        let model = DashboardModel(dependencies: fixture.dependencies)
        await model.load()
        #expect(model.missed?.routine.id == legs.id)

        model.dismissMissed()
        await model.load()

        #expect(model.missed == nil)
    }

    @Test("Sets per muscle group count only this week's workouts")
    func muscleSets() async throws {
        let fixture = try DashboardFixture()
        let library = ExerciseLibrary.exercises
        let chest = try #require(library.first { $0.muscleGroup == .chest })
        let back = try #require(library.first { $0.muscleGroup == .back })
        try await fixture.finishWorkout(daysAgo: 1, sets: 2, of: back)
        try await fixture.finishWorkout(daysAgo: 2, sets: 3, of: chest)
        try await fixture.finishWorkout(daysAgo: 7, sets: 4, of: back)
        let model = DashboardModel(dependencies: fixture.dependencies)

        await model.load()

        #expect(model.muscleSets.map(\.muscle) == [.chest, .back])
        #expect(model.muscleSets.map(\.sets) == [3, 2])
    }
}
