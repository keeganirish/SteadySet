import Domain
import DomainTestDoubles
import Foundation
import PlacesViewModels
import Testing

@MainActor
struct SwitchPlaceModelTests {
    private let fixture = PlacesFixture()
    // The fixture's day, a Friday, is the last but one of a week that starts on Sunday.
    private let today = PlacesFixture.now

    private func routine(_ name: String, exercises names: [String]) async throws -> Routine {
        Routine(
            id: fixture.ids.make(),
            name: name,
            exercises: try names.map { name in
                let exercise = try #require(ExerciseLibrary.exercises.first { $0.name == name })
                return RoutineExercise(
                    id: fixture.ids.make(),
                    exerciseID: exercise.id,
                    targetSets: 3,
                    repRange: 8...12
                )
            },
            revision: await fixture.revisions.next()
        )
    }

    /// Push today and pull tomorrow, a gym with everything and a hotel with dumbbells.
    private func plan() async throws -> (push: Routine, hotel: GymProfile) {
        let push = try await routine("Push", exercises: ["Barbell Bench Press", "Lateral Raise"])
        let pull = try await routine("Pull", exercises: ["Barbell Row"])
        let revision = await fixture.revisions.next()
        let hotel = GymProfile(id: fixture.ids.make(), name: "Hotel", equipment: [.dumbbell], revision: revision)
        let gym = GymProfile.standard(named: "Gym", for: nil, revision: revision)
        let tomorrow = try #require(fixture.calendar.date(byAdding: .day, value: 1, to: today))
        let days = try [(today, push), (tomorrow, pull)].map { date, routine in
            let weekday = try #require(Weekday(of: date, calendar: fixture.calendar))
            return PlannedDay(weekday: weekday, routineID: routine.id, revision: revision)
        }
        try await fixture.stores.save(PlanChanges(routines: [push, pull], days: days, places: [gym, hotel]))
        return (push, hotel)
    }

    private func loadedModel(for routine: Routine) async -> SwitchPlaceModel {
        let model = SwitchPlaceModel(routine, on: today, dependencies: fixture.dependencies)
        await model.load()
        return model
    }

    private func week() async throws -> WeekPlan {
        try await WeekPlan.load(from: fixture.stores)
    }

    private func placeName(daysFromToday offset: Int) async throws -> String? {
        let day = try #require(fixture.calendar.date(byAdding: .day, value: offset, to: today))
        return try await week().place(on: day, calendar: fixture.calendar)?.name
    }

    @Test("Switching one day saves the reviewed version and leaves other weeks alone")
    func switchesOneDay() async throws {
        let (push, hotel) = try await plan()
        let model = await loadedModel(for: push)
        #expect(model.placeID == GymProfile.defaultID && !model.canSave)

        model.choose(hotel.id)
        #expect(model.versions.map(\.replacements.count) == [1])
        let trained = try #require(await model.save())

        #expect(trained.versionOf == push.id && trained.exercises.count == 2)
        #expect(try await week().versions(of: push.id) == [trained])
        #expect(try await placeName(daysFromToday: 0) == "Hotel")
        #expect(try await placeName(daysFromToday: 7) == "Gym")
    }

    @Test("The version is suggested once; the next switch uses the saved one")
    func reusesVersion() async throws {
        let (push, hotel) = try await plan()
        let first = await loadedModel(for: push)
        first.choose(hotel.id)
        let version = try #require(await first.save())

        let back = await loadedModel(for: version)
        #expect(back.placeID == hotel.id)
        back.choose(GymProfile.defaultID)
        #expect(await back.save()?.id == push.id)

        let again = await loadedModel(for: push)
        again.choose(hotel.id)
        #expect(again.versions.isEmpty)
        #expect(await again.save() == version)
    }

    @Test("The rest of the week switches every workout day left, each with its version")
    func switchesRestOfWeek() async throws {
        let (push, hotel) = try await plan()
        let model = await loadedModel(for: push)
        #expect(model.spans == [.day, .restOfWeek, .everyWeek])

        model.choose(hotel.id)
        model.choose(.restOfWeek)
        #expect(model.versions.map(\.original.name) == ["Push", "Pull"])
        _ = await model.save()

        #expect(try await placeName(daysFromToday: 1) == "Hotel")
        #expect(try await placeName(daysFromToday: 7) == "Gym")
    }

    @Test("Every week moves the weekday for good")
    func switchesEveryWeek() async throws {
        let (push, hotel) = try await plan()
        let model = await loadedModel(for: push)

        model.choose(hotel.id)
        model.choose(.everyWeek)
        _ = await model.save()

        #expect(try await placeName(daysFromToday: 0) == "Hotel")
        #expect(try await placeName(daysFromToday: 7) == "Hotel")
        #expect(try await placeName(daysFromToday: 1) == "Gym")
    }

    @Test("A day can't be switched once its workout has a set or is finished")
    func tooLate() async throws {
        let (push, hotel) = try await plan()
        var workout = Workout(
            id: fixture.ids.make(),
            routineID: push.id,
            startedAt: today,
            revision: await fixture.revisions.next()
        )
        var set = WorkoutSet(
            id: fixture.ids.make(),
            workoutID: workout.id,
            exerciseID: fixture.ids.make(),
            position: 0,
            reps: 5,
            weight: .zero,
            revision: await fixture.revisions.next()
        )
        try await fixture.stores.save(workout, sets: [set])
        #expect(!(await loadedModel(for: push)).isTooLate)

        set.completedAt = today
        set.revision = await fixture.revisions.next()
        try await fixture.stores.save(workout, sets: [set])
        let model = await loadedModel(for: push)
        model.choose(hotel.id)
        #expect(model.isTooLate && !model.canSave)

        workout.end(at: today, in: .gmt)
        workout.revision = await fixture.revisions.next()
        try await fixture.stores.save(workout, sets: [])
        #expect(await loadedModel(for: push).isTooLate)
    }

    @Test("A version with every exercise left out can't be saved, and a failed save changes nothing")
    func refusals() async throws {
        let (push, hotel) = try await plan()
        let pull = try #require(try await week().routines.first { $0.id != push.id })
        let model = await loadedModel(for: pull)
        model.choose(hotel.id)
        #expect(model.spans == [.day])
        #expect(model.canSave)

        await fixture.stores.setFailsWrites(true)
        #expect(await model.save() == nil)
        #expect(model.failure == .saveFailed)

        model.versions[0].replacements[0].choice = nil
        #expect(!model.canSave)
    }
}
