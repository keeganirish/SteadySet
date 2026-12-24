import Domain
import Foundation
import Testing

@testable import RoutinesViewModels

@MainActor
struct ReceivedWorkoutsModelTests {
    private let fixture = RoutinesFixture()

    @Test("Saving to routines adds the workouts and the friend's own exercise, and plans no day")
    func saveOnly() async throws {
        let sled = CustomMovement(name: "Sled Push", muscleGroup: .quadriceps, equipment: .machine)
        let legs = shared("Leg Day", .custom(sled), on: [.friday])
        let model = try await opened([try push(on: [.monday]), legs])

        #expect(await fixture.stores.routines().isEmpty)
        await model.save()

        #expect(await fixture.stores.routines().map(\.name) == ["Leg Day", "Push Day"])
        #expect(await fixture.stores.exercises().map(\.name) == ["Sled Push"])
        #expect(await fixture.stores.plannedDays().isEmpty)
        #expect(model.replaced != nil)
    }

    @Test("A friend's push day is suggested in place of the person's own, on that day only")
    func addMatches() async throws {
        let own = try await store("My Push", "Dumbbell Bench Press", on: [.tuesday, .friday])
        let legs = try await store("My Legs", "Leg Press", on: [.thursday])
        let model = try await opened([try push(on: [.monday])])

        #expect(model.placements == [.add])
        let arranged = model.arrangement(for: .add)
        #expect(model.routine(arranged.days[.tuesday])?.name == "Push Day")
        #expect(model.routine(arranged.days[.thursday])?.id == legs.id)
        #expect(model.routine(arranged.days[.friday])?.id == own.id)
        await model.save(arranged)

        let week = try await WeekPlan.load(from: fixture.stores)
        #expect(week[.tuesday]?.name == "Push Day")
        #expect(week.weekdays(of: own.id) == [.friday])
    }

    @Test("With no similar workout, no day is suggested and the person picks one")
    func addWithoutMatch() async throws {
        _ = try await store("My Legs", "Leg Press", on: [.thursday])
        let model = try await opened([try push(on: [.monday])])
        var arranged = model.arrangement(for: .add)
        #expect(!arranged.hasChanges)

        let received = try #require(model.workouts?.routines.first).routine
        arranged.set(received.id, on: .saturday)

        #expect(arranged.hasChanges)
        #expect(arranged.dayCounts.after == 2)
    }

    @Test("Replacing the week with more workouts offers to keep the person's number of days")
    func replaceWithMore() async throws {
        _ = try await store("My Legs", "Leg Press", on: [.monday])
        let rows = shared("Row Day", .builtIn(try libraryID("Barbell Row")), on: [.tuesday])
        let model = try await opened([try push(on: [.monday]), rows])
        #expect(model.placements == [.add, .replace])

        var arranged = model.arrangement(for: .replace)
        #expect(arranged.alternative == .keepDayCount(1))
        #expect(arranged.dayCounts.after == 2)
        arranged.usesAlternative = true
        #expect(arranged.dayCounts.after == 1)
        await model.save(arranged)

        let week = try await WeekPlan.load(from: fixture.stores)
        #expect(week[.monday]?.name == "Push Day")
        #expect(week.workoutDays == [.monday])
        #expect(Set(week.routines.map(\.name)) == ["My Legs", "Push Day", "Row Day"])
    }

    @Test("Replacing the week with fewer workouts offers to keep the current ones on the other days")
    func replaceWithFewer() async throws {
        let legs = try await store("My Legs", "Leg Press", on: [.monday, .wednesday, .friday])
        let model = try await opened([try push(on: [.monday, .friday])])

        var arranged = model.arrangement(for: .replace)
        #expect(arranged.alternative == .keepOtherDays)
        #expect(model.routine(arranged.days[.wednesday]) == nil)

        arranged.usesAlternative = true
        #expect(model.routine(arranged.days[.wednesday])?.id == legs.id)
    }

    @Test("An empty week starts from the friend's days, even for one workout")
    func emptyWeek() async throws {
        let week = try await opened([try push(on: [.tuesday, .saturday])])
        #expect(week.placements == [.startWeek])
        let arranged = week.arrangement(for: .startWeek)
        #expect(arranged.days.keys.sorted { $0.rawValue < $1.rawValue } == [.tuesday, .saturday])

        let single = try await opened([try push(on: [.tuesday])])
        #expect(single.placements == [.add])
        let singleDay = single.arrangement(for: .add)
        #expect(single.routine(singleDay.days[.tuesday])?.name == "Push Day")
    }

    @Test("A changed day keeps the place it is trained at every week")
    func keepsPlace() async throws {
        let own = try await store("My Push", "Dumbbell Bench Press", on: [])
        let revision = await fixture.dependencies.revisions.next()
        let hotel = GymProfile(id: fixture.ids.make(), name: "Hotel", equipment: [.dumbbell], revision: revision)
        let monday = PlannedDay(weekday: .monday, routineID: own.id, gymProfileID: hotel.id, revision: revision)
        try await fixture.stores.save(PlanChanges(days: [monday], places: [hotel]))
        let model = try await opened([try push(on: [.monday])])

        let arranged = model.arrangement(for: .add)
        await model.save(arranged)

        let days = await fixture.stores.plannedDays()
        #expect(days.map(\.gymProfileID) == [hotel.id])
        #expect(days.map(\.routineID) != [own.id])
    }

    @Test("Workouts the person already has aren't saved twice or listed twice as choices")
    func alreadyOwned() async throws {
        let first = try await opened([try push(on: [.monday])])
        await first.save()

        let again = try await opened([try push(on: [.monday])])

        #expect(again.ownsAll)
        #expect(again.ownChoices(for: .monday).isEmpty)
        await again.save()
        #expect(await fixture.stores.routines().count == 1)
    }

    @Test("Equipment the person didn't choose in setup is pointed out")
    func missingEquipment() async throws {
        let model = try await opened([try push(on: [])], in: RoutinesFixture(equipment: [.dumbbell, .bench]))
        #expect(model.missingEquipment == [.barbell])

        let unanswered = try await opened([try push(on: [])], in: RoutinesFixture())
        #expect(unanswered.missingEquipment.isEmpty)
    }

    @Test("A damaged link says so and offers nothing to save")
    func badLink() async throws {
        let link = try RoutinesFixture.shareLink.url(for: SharedWorkouts(routines: [try push(on: [])]))
        let damaged = try #require(URL(string: link.absoluteString + "A"))
        let model = ReceivedWorkoutsModel(link: damaged, dependencies: fixture.dependencies)

        await model.load()
        await model.save()

        #expect(model.linkError == .unreadable)
        #expect(model.workouts == nil)
        #expect(model.replaced == nil)
    }

    @Test("A failed save stores nothing, says so, and can be tried again")
    func failedSave() async throws {
        let model = try await opened([try push(on: [.monday])])
        let arranged = model.arrangement(for: .add)
        await fixture.stores.setFailsWrites(true)
        await model.save(arranged)
        #expect(model.failure == .saveFailed)
        #expect(model.replaced == nil)

        await fixture.stores.setFailsWrites(false)
        await model.save(arranged)

        #expect(try await WeekPlan.load(from: fixture.stores)[.monday]?.name == "Push Day")
    }

    private func opened(
        _ routines: [SharedRoutine],
        in phone: RoutinesFixture? = nil
    ) async throws -> ReceivedWorkoutsModel {
        let link = try RoutinesFixture.shareLink.url(for: SharedWorkouts(routines: routines))
        let model = ReceivedWorkoutsModel(link: link, dependencies: (phone ?? fixture).dependencies)
        await model.load()
        return model
    }

    private func push(on weekdays: Set<Weekday>) throws -> SharedRoutine {
        shared("Push Day", .builtIn(try libraryID("Barbell Bench Press")), on: weekdays)
    }

    private func shared(_ name: String, _ movement: SharedMovement, on weekdays: Set<Weekday>) -> SharedRoutine {
        let exercise = SharedExercise(movement: movement, targetSets: 3, repRange: 8...12, rest: nil)
        return SharedRoutine(name: name, weekdays: weekdays, exercises: [exercise])
    }

    private func libraryID(_ name: String) throws -> UUID {
        try #require(ExerciseLibrary.exercises.first { $0.name == name }).id
    }

    private func store(_ name: String, _ exercise: String, on weekdays: Set<Weekday>) async throws -> Routine {
        let revision = await fixture.dependencies.revisions.next()
        let entry = RoutineExercise(
            id: fixture.ids.make(),
            exerciseID: try libraryID(exercise),
            targetSets: 3,
            repRange: 8...12
        )
        let routine = Routine(id: fixture.ids.make(), name: name, exercises: [entry], revision: revision)
        let days = weekdays.map { PlannedDay(weekday: $0, routineID: routine.id, revision: revision) }
        try await fixture.stores.save([routine], days: days)
        return routine
    }
}
