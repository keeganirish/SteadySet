import Domain
import Foundation
import Testing

@testable import LoggingViewModels

@MainActor
struct WorkoutLogModelTests {
    private let fixture = LoggingFixture()

    private func started(sets: Int = 2) async throws -> WorkoutLogModel {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        await model.start(try await fixture.routine(sets: sets))
        return model
    }

    @Test("Starting stores the workout and every planned set before the first tap")
    func startSavesPlan() async throws {
        let model = try await started(sets: 3)

        let workout = try #require(model.workout)
        #expect(await fixture.stores.unfinishedWorkout() == workout)
        #expect(await fixture.stores.sets(inWorkout: workout.id).count == 3)
    }

    @Test("A second start while a workout is in progress changes nothing")
    func startIsIgnoredWhileActive() async throws {
        let model = try await started()
        let first = model.workout

        await model.start(try await fixture.routine(sets: 1))

        #expect(model.workout == first)
    }

    @Test("Two starts at once, as from a double tap, store one workout")
    func doubleStart() async throws {
        let model = WorkoutLogModel(dependencies: fixture.dependencies)
        let routine = try await fixture.routine(sets: 1)

        async let first: Void = model.start(routine)
        async let second: Void = model.start(routine)
        _ = await (first, second)
        await model.discard()

        // A second workout would still be unfinished here and reopen at the next launch.
        #expect(await fixture.stores.unfinishedWorkout() == nil)
    }

    @Test("A weight typed just before the check is kept when both save at once")
    func overlappingEdits() async throws {
        let model = try await started()
        let set = try #require(model.setList.sets.first)

        async let typed: Void = model.updateWeight(of: set.id, to: 140)
        async let checked: Void = model.toggleCompletion(of: set.id)
        _ = await (typed, checked)

        let stored = await fixture.stores.sets(inWorkout: set.workoutID).first { $0.id == set.id }
        #expect(stored?.weight == Weight(140, .pounds))
        #expect(stored?.completedAt == LoggingFixture.now)
    }

    @Test("Checking off a set saves it and starts the exercise's rest")
    func checkOffSavesAndRests() async throws {
        let model = try await started()
        let set = try #require(model.setList.sets.first)

        await model.toggleCompletion(of: set.id)

        let stored = await fixture.stores.sets(inWorkout: set.workoutID).first { $0.id == set.id }
        #expect(stored?.completedAt == LoggingFixture.now)
        let rest = try #require(try fixture.bench.defaultRest)
        #expect(model.rest.endsAt == LoggingFixture.now.addingTimeInterval(rest.timeInterval))
    }

    @Test("A relaunch restores the workout with its checked-off sets")
    func restoresAfterRelaunch() async throws {
        let model = try await started()
        let set = try #require(model.setList.sets.first)
        await model.toggleCompletion(of: set.id)

        let relaunched = WorkoutLogModel(dependencies: fixture.dependencies)
        await relaunched.restore()

        #expect(relaunched.workout == model.workout)
        #expect(relaunched.setList.sets.map(\.completedAt) == [LoggingFixture.now, nil])
        #expect(relaunched.routine?.name == "Push")
    }

    @Test("A weight is stored in grams from the exercise's unit")
    func updatesWeight() async throws {
        let model = try await started()
        let set = try #require(model.setList.sets.first)

        await model.updateWeight(of: set.id, to: 135)

        let stored = await fixture.stores.sets(inWorkout: set.workoutID).first { $0.id == set.id }
        #expect(stored?.weight == Weight(135, .pounds))
    }

    @Test("Impossible values are refused and nothing is saved", arguments: [-5.0, .infinity])
    func rejectsInvalidWeight(value: Double) async throws {
        let model = try await started()
        let set = try #require(model.setList.sets.first)

        await model.updateWeight(of: set.id, to: value)
        await model.updateReps(of: set.id, to: -1)

        #expect(model.failure == .invalidValue)
        #expect(await fixture.stores.sets(inWorkout: set.workoutID).first == set)
    }

    @Test("Repeat last set adds a stored copy after the exercise's sets")
    func repeatsLastSet() async throws {
        let model = try await started()
        let exerciseID = try fixture.bench.id

        await model.repeatLastSet(of: exerciseID)

        let workoutID = try #require(model.workout?.id)
        #expect(model.setList.sets.count == 3)
        #expect(await fixture.stores.sets(inWorkout: workoutID).map(\.id) == model.setList.sets.map(\.id))
    }

    @Test("A failed save puts the screen back to what's stored")
    func revertsOnFailure() async throws {
        let model = try await started()
        let before = model.setList
        await fixture.stores.setFailsWrites(true)

        await model.removeSet(try #require(before.sets.first).id)

        #expect(model.setList == before)
        #expect(model.failure == .saveFailed)
    }

    @Test("Barbell lifts can show their plates; other exercises can't")
    func barbellOnly() async throws {
        let model = try await started()

        #expect(model.isBarbell(try fixture.bench.id))
        #expect(!model.isBarbell(fixture.ids.make()))
    }

    @Test("Warm-ups ramp to the first working set, go before it, and aren't offered twice")
    func addsWarmUps() async throws {
        let model = try await started()
        let benchID = try fixture.bench.id
        for set in model.setList.sets {
            await model.updateWeight(of: set.id, to: 225)
        }
        #expect(model.warmUps(for: benchID).count == 4)

        await model.addWarmUps(to: benchID)

        #expect(model.setList.sets.map(\.kind) == [.warmUp, .warmUp, .warmUp, .warmUp, .working, .working])
        #expect(model.setList.sets.map(\.position) == Array(0..<6))
        #expect(await fixture.stores.sets(inWorkout: try #require(model.workout?.id)).count == 6)
        #expect(model.warmUps(for: benchID).isEmpty)
    }

    @Test("Notes on a set and on the workout are saved trimmed, and blank text removes them")
    func savesNotes() async throws {
        let model = try await started()
        let set = try #require(model.setList.sets.first)
        let workoutID = try #require(model.workout?.id)

        await model.updateNote(of: set.id, to: "  Paused reps \n")
        await model.updateWorkoutNote(to: "Felt strong")
        #expect(await fixture.stores.sets(inWorkout: workoutID).first?.note == "Paused reps")
        #expect(await fixture.stores.unfinishedWorkout()?.note == "Felt strong")

        await model.updateNote(of: set.id, to: " ")
        await model.updateWorkoutNote(to: String(repeating: "a", count: 2_001))
        #expect(model.setList.sets.first?.note == nil)
        #expect(model.failure == .invalidValue)
        #expect(model.workout?.note == "Felt strong")
    }

    @Test("A set's effort is saved, cleared with nil, and refused outside 1 to 10")
    func ratesEffort() async throws {
        let model = try await started()
        let set = try #require(model.setList.sets.first)

        await model.updateEffort(of: set.id, to: 8.5)
        #expect(model.setList.sets.first?.rpe == 8.5)
        await model.updateEffort(of: set.id, to: 11)
        #expect(model.failure == .invalidValue)
        #expect(model.setList.sets.first?.rpe == 8.5)
        await model.updateEffort(of: set.id, to: nil)
        #expect(await fixture.stores.sets(inWorkout: try #require(model.workout?.id)).first?.rpe == nil)
        #expect(WorkoutLogModel.effortRatings.first == 6 && WorkoutLogModel.effortRatings.last == 10)
    }
}
