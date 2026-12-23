import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct FinishWorkoutTests {
    private static let hour: TimeInterval = 3_600
    private static let fiveMinutes: TimeInterval = 300
    private let fixture = LoggingFixture()

    private func loggedOneOfTwoSets() async throws -> WorkoutLogModel {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: 2))
        let set = try #require(model.setList.sets.first)
        await model.updateReps(of: set.id, to: 7)
        await model.toggleCompletion(of: set.id)
        return model
    }

    @Test("Finishing keeps only checked-off sets and ends the session")
    func finishKeepsDoneSets() async throws {
        let model = try await loggedOneOfTwoSets()
        let workoutID = try #require(model.workout?.id)

        await model.finish(updatingRoutine: false)

        #expect(!model.isActive)
        #expect(await fixture.stores.finishedWorkouts().map(\.id) == [workoutID])
        #expect(await fixture.stores.sets(inWorkout: workoutID).map(\.reps) == [7])
        #expect(await fixture.stores.routines().first?.exercises.first?.targetSets == 2)
        #expect(await fixture.health.recorded.map(\.id) == [workoutID])
    }

    @Test("Finishing records the phone's UTC offset, and correcting the end time keeps it")
    func recordsOffset() async throws {
        let model = try await loggedOneOfTwoSets()
        let offset = LoggingFixture.timeZone.secondsFromGMT(for: LoggingFixture.now)

        await model.finish(updatingRoutine: false)
        #expect(await fixture.stores.finishedWorkouts().first?.utcOffsetSeconds == offset)

        await model.saveEndTime(LoggingFixture.now, for: try #require(await model.editEndTime()))
        #expect(await fixture.stores.finishedWorkouts().first?.utcOffsetSeconds == offset)
    }

    /// Finishes a one-set workout twelve hours after the set was checked off.
    private func finishForgotten(_ fixture: LoggingFixture, _ clock: MovableClock) async throws -> WorkoutLogModel {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: 1))
        await model.toggleCompletion(of: try #require(model.setList.sets.first).id)
        #expect(model.forgottenSince == nil)
        clock.advance(by: Self.hour * 12)
        #expect(model.forgottenSince == LoggingFixture.now)
        await model.finish(updatingRoutine: false)
        return model
    }

    @Test("A workout finished hours after its last set ends five minutes after that set")
    func forgottenWorkout() async throws {
        let clock = MovableClock(LoggingFixture.now)
        let fixture = LoggingFixture(now: { clock.now })

        let model = try await finishForgotten(fixture, clock)

        let end = LoggingFixture.now.addingTimeInterval(Self.fiveMinutes)
        #expect(await fixture.stores.finishedWorkouts().first?.endedAt == end)
        #expect(await fixture.health.recorded.first?.endedAt == end)
        #expect(model.recap?.duration == .seconds(Self.fiveMinutes))
    }

    @Test("The end time can be corrected from the recap, between the last set and now")
    func correctsEndTime() async throws {
        let clock = MovableClock(LoggingFixture.now)
        let fixture = LoggingFixture(now: { clock.now })
        let model = try await finishForgotten(fixture, clock)
        let edit = try #require(await model.editEndTime())
        #expect(edit.range == LoggingFixture.now...clock.now)

        let corrected = LoggingFixture.now.addingTimeInterval(Self.hour)
        await model.saveEndTime(corrected, for: edit)
        #expect(await fixture.stores.finishedWorkouts().first?.endedAt == corrected)
        #expect(await fixture.health.recorded.last?.endedAt == corrected)
        #expect(model.recap?.endedAt == corrected)

        await model.saveEndTime(LoggingFixture.now.addingTimeInterval(-Self.hour), for: edit)
        #expect(await fixture.stores.finishedWorkouts().first?.endedAt == LoggingFixture.now)
    }

    @Test("Correcting a past workout's end time keeps a note typed meanwhile; a failed save changes nothing")
    func correctsPastEndTime() async throws {
        let clock = MovableClock(LoggingFixture.now)
        let fixture = LoggingFixture(now: { clock.now })
        _ = try await finishForgotten(fixture, clock)
        let past = WorkoutLogModel(dependencies: fixture.dependencies)
        await past.open(try #require(await fixture.stores.finishedWorkouts().first))
        let edit = try #require(await past.editEndTime())

        await past.updateWorkoutNote(to: "Easy")
        await past.saveEndTime(clock.now, for: edit)
        #expect(past.workout?.endedAt == clock.now)
        #expect(await fixture.stores.finishedWorkouts().first?.note == "Easy")

        await fixture.stores.setFailsWrites(true)
        await past.saveEndTime(LoggingFixture.now, for: edit)
        #expect(past.workout?.endedAt == clock.now)
        #expect(past.failure == .saveFailed)
    }

    @Test("Finishing shows a recap of the checked-off sets until it's closed")
    func finishShowsRecap() async throws {
        let model = try await loggedOneOfTwoSets()
        let workoutID = try #require(model.workout?.id)

        await model.finish(updatingRoutine: false)

        let recap = try #require(model.recap)
        let done = await fixture.stores.sets(inWorkout: workoutID)
        #expect(recap.id == workoutID)
        #expect(recap.routineName == "Push")
        #expect(recap.sets == 1)
        #expect(recap.volumeInGrams == done.map(\.volumeInGrams).reduce(0, +))
        #expect(recap.volume == recap.unit.amount(ofGrams: recap.volumeInGrams))
        #expect(recap.records == 0)
        #expect(recap.duration == .zero)
    }

    @Test("Save and update routine sets its targets to what was done and keeps the rep range")
    func finishUpdatesRoutine() async throws {
        let model = try await loggedOneOfTwoSets()

        await model.finish(updatingRoutine: true)

        let entry = try #require(await fixture.stores.routines().first?.exercises.first)
        #expect(entry.targetSets == 1)
        #expect(entry.repRange == 5...8)
    }

    @Test("A finish that can't be saved keeps the workout open")
    func failedFinishKeepsWorkout() async throws {
        let model = try await loggedOneOfTwoSets()
        await fixture.stores.setFailsWrites(true)

        await model.finish(updatingRoutine: false)

        #expect(model.isActive)
        #expect(model.failure == .saveFailed)
        #expect(await fixture.health.recorded.isEmpty)
    }

    @Test("Discarding hides the workout everywhere")
    func discardHides() async throws {
        let model = try await loggedOneOfTwoSets()

        await model.discard()

        #expect(!model.isActive)
        #expect(await fixture.stores.unfinishedWorkout() == nil)
        #expect(await fixture.stores.finishedWorkouts().isEmpty)
        #expect(await fixture.stores.sets(ofExercise: try fixture.bench.id).isEmpty)
        #expect(await fixture.health.recorded.isEmpty)
    }

    @Test("Last session's values are shown beside the matching set")
    func showsLastTime() async throws {
        let first = WorkoutLogModel(dependencies: fixture.dependencies)
        await first.start(try await fixture.routine(sets: 2))
        let done = try #require(first.setList.sets.first)
        await first.updateReps(of: done.id, to: 9)
        await first.toggleCompletion(of: done.id)
        await first.finish(updatingRoutine: false)
        let routine = try #require(await fixture.stores.routines().first)

        let second = WorkoutLogModel(dependencies: fixture.dependencies)
        await second.start(routine)

        let sets = second.setList.sets
        #expect(second.lastTime(for: sets[0])?.reps == 9)
        #expect(second.lastTime(for: sets[1]) == nil)
        #expect(sets.map(\.reps) == [9, 9])
    }
}
