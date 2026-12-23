import Domain
import Foundation
import Testing

@testable import RoutinesViewModels

@MainActor
struct RoutineListModelTests {
    private let fixture = RoutinesFixture()

    private func savedRoutine(_ name: String) async throws -> Routine {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        editor.name = name
        editor.add(try fixture.bench)
        _ = await editor.save()
        return try #require(await fixture.stores.routines().first { $0.name == name })
    }

    @Test("Loading lists stored routines by name")
    func loads() async throws {
        _ = try await savedRoutine("Push")
        _ = try await savedRoutine("Legs")
        let list = RoutineListModel(dependencies: fixture.dependencies)

        await list.load()

        #expect(list.week.routines.map(\.name) == ["Legs", "Push"])
        #expect(list.catalog[try fixture.bench.id] != nil)
    }

    @Test("Search finds a routine by its name or an exercise in it, ignoring case")
    func search() async throws {
        _ = try await savedRoutine("Monday")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        #expect(!list.isSearching)

        for query in [" monday ", try fixture.bench.name.uppercased()] {
            list.query = query
            #expect(list.isSearching)
            #expect(list.results.flatMap(\.routines).map(\.name) == ["Monday"])
        }

        list.query = "swimming"
        #expect(list.results.isEmpty)
    }

    @Test("Each routine shows when it was last finished; one never done shows nothing")
    func lastDone() async throws {
        let (push, legs) = (try await savedRoutine("Push"), try await savedRoutine("Legs"))
        let earlier = try #require(
            Calendar(identifier: .gregorian).date(byAdding: .day, value: -2, to: RoutinesFixture.now)
        )
        for end in [RoutinesFixture.now, earlier] {
            var workout = Workout(
                id: fixture.ids.make(),
                routineID: push.id,
                startedAt: end,
                revision: await fixture.dependencies.revisions.next()
            )
            workout.end(at: end, in: .gmt)
            try await fixture.stores.save(workout, sets: [])
        }
        let list = RoutineListModel(dependencies: fixture.dependencies)

        await list.load()

        #expect(list.lastDone[push.id] == RoutinesFixture.now)
        #expect(list.lastDone[legs.id] == nil)
    }

    @Test("Deleting hides the routine and undo brings it back")
    func deleteAndUndo() async throws {
        let routine = try await savedRoutine("Push")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()

        await list.remove(routine)
        #expect(list.week.routines.isEmpty)
        #expect(await fixture.stores.routines().isEmpty)

        await list.undo()
        #expect(list.week.routines.map(\.id) == [routine.id])
        #expect(list.undoable == nil)
    }

    @Test("A delete that can't be saved leaves the routine listed")
    func failedDeleteKeepsRoutine() async throws {
        let routine = try await savedRoutine("Push")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        await fixture.stores.setFailsWrites(true)

        await list.remove(routine)

        #expect(list.week.routines.map(\.id) == [routine.id])
        #expect(list.failure == .saveFailed)
        #expect(list.undoable == nil)
    }

    @Test("Changing a day replaces its workout every week, and undo brings the old one back")
    func planAndUndo() async throws {
        let (push, legs) = (try await savedRoutine("Push"), try await savedRoutine("Legs"))
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        await list.plan(push.id, on: .monday)
        await list.plan(push.id, on: .friday)

        await list.plan(legs.id, on: .friday)
        #expect(list.week[.monday]?.id == push.id)
        #expect(list.week[.friday]?.id == legs.id)

        await list.undo()
        #expect(list.week[.friday]?.id == push.id)
        #expect(list.undoable == nil)
    }

    @Test("Choosing rest empties the day; choosing what it already has changes nothing")
    func planRest() async throws {
        let push = try await savedRoutine("Push")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        await list.plan(push.id, on: .monday)
        await list.plan(nil, on: .monday)
        #expect(list.week.workoutDays.isEmpty)
        list.dismissUndo()

        await list.plan(nil, on: .monday)

        #expect(list.undoable == nil)
    }

    @Test("Deleting a planned routine rests its days, and undo restores them")
    func deletePlanned() async throws {
        let push = try await savedRoutine("Push")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        await list.plan(push.id, on: .monday)

        await list.remove(push)
        #expect(list.week.workoutDays.isEmpty)

        await list.undo()
        #expect(list.week.workoutDays == [.monday])
    }

    @Test("A day's choices start with the kind of workout it has now")
    func choices() async throws {
        let push = try await savedRoutine("Push")
        var legs = try await savedRoutine("Legs")
        legs.category = .lowerBody
        legs.revision = await fixture.dependencies.revisions.next()
        try await fixture.stores.save(legs)
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        await list.plan(legs.id, on: .tuesday)

        #expect(list.choices(for: .tuesday).map(\.category) == [.lowerBody, .push])
        #expect(list.choices(for: .monday).first?.routines.map(\.id) == [push.id])
    }

    @Test("A day that can't be saved keeps its workout and says so")
    func failedPlan() async throws {
        let push = try await savedRoutine("Push")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        await fixture.stores.setFailsWrites(true)

        await list.plan(push.id, on: .monday)

        #expect(list.week[.monday] == nil)
        #expect(list.failure == .saveFailed)
        #expect(list.undoable == nil)
    }

    @Test("Undoing a filled week restores every day and deletes the routines it added")
    func undoAutofill() async throws {
        let push = try await savedRoutine("Push")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        await list.plan(push.id, on: .monday)
        let before = await fixture.stores.plannedDays()
        let added = try await savedRoutine("Suggested")
        await list.plan(added.id, on: .monday)
        await list.plan(added.id, on: .friday)

        list.offerUndo(of: .autofilled(ReplacedWeek(days: before, added: [added])))
        await list.undo()

        #expect(list.week[.monday]?.id == push.id)
        #expect(list.week.workoutDays == [.monday])
        #expect(list.week.routines.map(\.id) == [push.id])
        #expect(list.undoable == nil)
    }
}

extension RoutineListModelTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// Adds a gym and a hotel with its own version of `routine`, and moves today to the hotel.
    private func saveHotelVersion(of routine: Routine) async throws -> Routine {
        let revision = await fixture.dependencies.revisions.next()
        let gym = GymProfile.standard(named: "Gym", for: nil, revision: revision)
        let hotel = GymProfile(id: fixture.ids.make(), name: "Hotel", equipment: [], revision: revision)
        let version = Routine(
            id: fixture.ids.make(),
            name: routine.name,
            exercises: routine.exercises,
            gymProfileID: hotel.id,
            versionOf: routine.id,
            revision: revision
        )
        let today = CalendarDay(containing: RoutinesFixture.now, in: calendar)
        let switched = SwitchedDay(day: today, gymProfileID: hotel.id, revision: revision)
        try await fixture.stores.save(PlanChanges(routines: [version], switchedDays: [switched], places: [gym, hotel]))
        return version
    }

    @Test("Changing a day's routine keeps the day's place and points out the version it lacks")
    func keepsPlaceAndAsksForVersion() async throws {
        let (push, legs) = (try await savedRoutine("Push"), try await savedRoutine("Legs"))
        let revision = await fixture.dependencies.revisions.next()
        let hotel = GymProfile(id: fixture.ids.make(), name: "Hotel", equipment: [], revision: revision)
        let gym = GymProfile.standard(named: "Gym", for: nil, revision: revision)
        let day = PlannedDay(weekday: .monday, routineID: push.id, gymProfileID: hotel.id, revision: revision)
        try await fixture.stores.save(PlanChanges(days: [day], places: [gym, hotel]))
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()

        await list.plan(legs.id, on: .monday)

        #expect(await fixture.stores.plannedDays().map(\.gymProfileID) == [hotel.id])
        #expect(list.missingVersion(on: .monday, calendar: calendar)?.routine.id == legs.id)
        #expect(list.missingVersion(on: .tuesday, calendar: calendar) == nil)
    }

    @Test("A routine and its versions are one row, found by place, and renaming it renames them")
    func versionsShareRow() async throws {
        let push = try await savedRoutine("Push")
        _ = try await savedRoutine("Legs")
        let version = try await saveHotelVersion(of: push)
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()

        list.query = "hotel"
        #expect(list.results.flatMap(\.routines) == [push])
        #expect(list.week.variants(of: push).map(\.place.name) == ["Gym", "Hotel"])
        #expect(list.makeEditor(for: version).isVersion)

        let editor = list.makeEditor(for: push)
        editor.name = "Chest"
        #expect(await editor.save())
        #expect(await fixture.stores.routines().first { $0.id == version.id }?.name == "Chest")
    }

    @Test("Starting a routine uses its version for today's place")
    func startsVersionForToday() async throws {
        let push = try await savedRoutine("Push")
        let version = try await saveHotelVersion(of: push)
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()

        #expect(list.versionForToday(of: push, calendar: calendar) == version)
        #expect(list.week.routines == [push])
    }
}
