import Domain
import Foundation
import SwiftData
import Testing

@testable import Persistence

final class LibraryRepositoriesTests {
    private let start = Date(timeIntervalSince1970: 1_797_000_000)
    // A model context doesn't keep its container alive, so the test owns the container and
    // reaches the store through it.
    private let container: ModelContainer
    private var exercises: ExerciseRepository { ExerciseRepository(modelContainer: container) }
    private let tokyo = TimeZone(secondsFromGMT: 32_400) ?? .gmt
    private var routines: RoutineRepository {
        RoutineRepository(modelContainer: container, now: { [start] in start }, timeZone: tokyo)
    }
    private var profiles: any ProfileStore { ProfileRepository(modelContainer: container) }
    private var clock = HybridLogicalClock(node: StoreFixture.id(99))

    init() throws {
        container = try PersistentStore.makeContainer(at: .inMemory)
    }

    private func exercise(_ id: UInt8, name: String) -> Exercise {
        Exercise(
            id: StoreFixture.id(id),
            name: name,
            muscleGroup: .back,
            equipment: .cable,
            revision: clock.tick(now: start)
        )
    }

    private func routine(_ id: UInt8, name: String) -> Routine {
        let entry = RoutineExercise(
            id: StoreFixture.id(id + 1),
            exerciseID: StoreFixture.exerciseID,
            targetSets: 3,
            repRange: 8...12
        )
        return Routine(id: StoreFixture.id(id), name: name, exercises: [entry], revision: clock.tick(now: start))
    }

    @Test("A soft-deleted exercise still comes back, marked deleted, so past workouts keep its name")
    func exerciseSoftDelete() async throws {
        let kept = exercise(1, name: "Cable Row")
        var removed = exercise(2, name: "Straight-Arm Pulldown")
        try await exercises.save(kept)
        try await exercises.save(removed)

        removed.deletedAt = start
        removed.revision = clock.tick(now: start)
        try await exercises.save(removed)

        #expect(Set(try await exercises.exercises()) == [kept, removed])
    }

    @Test("An invalid exercise is rejected with the field to fix")
    func exerciseValidation() async {
        let blank = exercise(1, name: " ")

        await #expect(throws: PersistenceError.invalid(ValidationError(field: .name))) {
            try await self.exercises.save(blank)
        }
    }

    @Test("Routines come back by name, with their exercises")
    func routinesByName() async throws {
        let push = routine(1, name: "Push")
        let legs = routine(10, name: "Legs")
        try await routines.save(push)
        try await routines.save(legs)

        #expect(try await routines.routines() == [legs, push])
    }

    @Test("A deleted routine leaves the list but can still be read for its name")
    func deletedRoutineKeepsName() async throws {
        var push = routine(1, name: "Push")
        push.deletedAt = start
        try await routines.save(push)

        #expect(try await routines.routines().isEmpty)
        #expect(try await routines.deletedRoutines() == [push])
    }

    @Test("An older routine edit never overwrites a newer one")
    func staleRoutineSkipped() async throws {
        let original = routine(1, name: "Push")
        var renamed = original
        renamed.name = "Push A"
        renamed.revision = clock.tick(now: start)
        try await routines.save(renamed)

        try await routines.save(original)

        #expect(try await routines.routines().map(\.name) == ["Push A"])
    }

    private func planned(_ weekday: Weekday, _ routine: Routine?, at date: Date? = nil) -> PlannedDay {
        PlannedDay(weekday: weekday, routineID: routine?.id, revision: clock.tick(now: date ?? start))
    }

    @Test("Deleting a planned routine keeps the schedule it leaves, and its day becomes rest")
    func deletingPlannedRoutine() async throws {
        var push = routine(1, name: "Push")
        try await routines.save([push], days: [planned(.monday, push)])
        let done = Workout(id: StoreFixture.id(50), startedAt: start, endedAt: start, revision: clock.tick(now: start))
        try await WorkoutRepository(modelContainer: container).save(done, sets: [])

        push.deletedAt = start
        push.revision = clock.tick(now: start)
        try await routines.save([push], days: [])

        #expect(try await routines.pastSchedules().map(\.weekdays) == [[.monday]])
        #expect(try await WeekPlan.load(from: routines).workoutDays.isEmpty)
    }

    @Test("An older change to a day never overwrites a newer one, and an invalid routine saves no day")
    func daysResolveAndRollBack() async throws {
        let push = routine(1, name: "Push")
        let older = planned(.monday, nil)
        let newer = planned(.monday, push)
        try await routines.save([push], days: [newer])
        try await routines.save([], days: [older])
        #expect(try await routines.plannedDays() == [newer])

        await #expect(throws: PersistenceError.invalid(ValidationError(field: .name))) {
            try await self.routines.save([self.routine(20, name: " ")], days: [self.planned(.tuesday, push)])
        }
        #expect(try await routines.plannedDays() == [newer])
    }

    @Test("Changing workout days keeps the schedule they replace, once there are workouts to judge")
    func keepsReplacedSchedule() async throws {
        let push = routine(1, name: "Push")
        try await routines.save([push], days: [planned(.monday, push)])
        try await routines.save([], days: [planned(.monday, nil), planned(.tuesday, push)])
        #expect(try await routines.pastSchedules().isEmpty)

        let done = Workout(
            id: StoreFixture.id(50),
            startedAt: start,
            endedAt: start,
            revision: clock.tick(now: start)
        )
        try await WorkoutRepository(modelContainer: container).save(done, sets: [])
        // Another routine on the same day leaves the workout days as they are.
        let pull = routine(10, name: "Pull")
        try await routines.save([pull], days: [planned(.tuesday, pull)])
        // The phone's date was once set a year ahead, which revisions never go back from.
        let friday = planned(.friday, push, at: start.addingTimeInterval(31_536_000))
        try await routines.save([], days: [friday])

        let kept = PastSchedule(
            weekdays: [.tuesday],
            endedAt: start,
            utcOffsetSeconds: tokyo.secondsFromGMT(),
            revision: friday.revision
        )
        #expect(try await routines.pastSchedules() == [kept])
        try await routines.save(kept)
        #expect(try await routines.pastSchedules() == [kept])
    }

    @Test("Places and switched dates save together, and an invalid place saves neither")
    func placesAndSwitchedDays() async throws {
        let day = try #require(CalendarDay(encoded: "2026-12-23"))
        let unnamed = GymProfile(
            id: StoreFixture.id(30),
            name: " ",
            equipment: [.dumbbell],
            revision: clock.tick(now: start)
        )
        let switched = SwitchedDay(day: day, gymProfileID: unnamed.id, revision: clock.tick(now: start))
        await #expect(throws: PersistenceError.invalid(ValidationError(field: .name))) {
            try await self.routines.save(PlanChanges(switchedDays: [switched], places: [unnamed]))
        }
        #expect(try await routines.switchedDays().isEmpty)

        var hotel = unnamed
        hotel.name = "Hotel"
        try await routines.save(PlanChanges(switchedDays: [switched], places: [hotel]))
        #expect(try await routines.switchedDays() == [switched])
        #expect(try await routines.places() == [hotel])

        hotel.deletedAt = start
        hotel.revision = clock.tick(now: start)
        try await routines.save(PlanChanges(places: [hotel]))
        #expect(try await routines.places().isEmpty)
    }

    @Test("A routine saves together with the new exercise it needs, or neither does")
    func routineWithExercise() async throws {
        let sled = exercise(3, name: "Sled Push")
        let blank = exercise(4, name: " ")
        let push = routine(1, name: "Push")

        await #expect(throws: PersistenceError.invalid(ValidationError(field: .name))) {
            try await self.routines.save(PlanChanges(routines: [push], exercises: [sled, blank]))
        }
        #expect(try await routines.routines().isEmpty)
        #expect(try await exercises.exercises().isEmpty)

        try await routines.save(PlanChanges(routines: [push], exercises: [sled]))
        #expect(try await routines.routines() == [push])
        #expect(try await exercises.exercises() == [sled])
    }

    @Test("The profile is saved once and updated in place")
    func profileUpdatesInPlace() async throws {
        let first = UserProfile(id: StoreFixture.id(40), weightUnit: .pounds, revision: clock.tick(now: start))
        var finished = first
        finished.hasFinishedOnboarding = true
        finished.revision = clock.tick(now: start)

        #expect(try await profiles.profile() == nil)
        try await profiles.save(first)
        try await profiles.save(finished)
        #expect(try await profiles.profile() == finished)
    }

    @Test("Erasing removes every record, live or soft-deleted")
    func eraseRemovesEverything() async throws {
        var deleted = exercise(1, name: "Old Row")
        deleted.deletedAt = start
        try await exercises.save(deleted)
        try await exercises.save(exercise(2, name: "Cable Row"))
        try await routines.save(routine(10, name: "Pull"))
        let profile = UserProfile(id: StoreFixture.id(40), weightUnit: .pounds, revision: clock.tick(now: start))
        try await profiles.save(profile)

        try await StoreEraser(modelContainer: container).eraseAll()

        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<ExerciseEntity>()) == 0)
        #expect(try await routines.routines().isEmpty)
        #expect(try await profiles.profile() == nil)
    }
}
