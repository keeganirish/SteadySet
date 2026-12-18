import Domain
import Foundation
import Testing

struct LastSessionTests {
    private var fixture = SessionFixture()
    private let older = Fixture.id(20)
    private let newer = Fixture.id(21)

    @Test("The newest finished workout with checked-off sets is the last session")
    mutating func picksNewestFinished() throws {
        let old = try fixture.set(SessionFixture.bench, position: 0, pounds: 135, workoutID: older)
        let new = try fixture.set(SessionFixture.bench, position: 0, pounds: 145, workoutID: newer)
        let finished = [try SessionFixture.workout(newer), try SessionFixture.workout(older)]

        let last = LastSession.sets(of: SessionFixture.bench, in: [old, new], finished: finished)

        #expect(last == [new])
    }

    @Test("Sets from the workout in progress or a deleted workout are skipped")
    mutating func ignoresUnlistedWorkouts() throws {
        let old = try fixture.set(SessionFixture.bench, position: 0, workoutID: older)
        let current = try fixture.set(SessionFixture.bench, position: 0, workoutID: newer)

        let last = LastSession.sets(
            of: SessionFixture.bench,
            in: [old, current],
            finished: [try SessionFixture.workout(older)]
        )

        #expect(last == [old])
    }

    @Test("A workout where the exercise was only planned doesn't hide an earlier real one")
    mutating func skipsUncheckedSessions() throws {
        let done = try fixture.set(SessionFixture.bench, position: 0, workoutID: older)
        let skipped = try fixture.set(SessionFixture.bench, position: 0, workoutID: newer, isCompleted: false)
        let finished = [try SessionFixture.workout(newer), try SessionFixture.workout(older)]

        #expect(LastSession.sets(of: SessionFixture.bench, in: [done, skipped], finished: finished) == [done])
    }

    @Test("Planned sets copy last session set by set, repeating its last set when the plan has more")
    mutating func prefillsFromLastSession() throws {
        let last = [
            try fixture.set(SessionFixture.bench, position: 0, reps: 8, pounds: 135),
            try fixture.set(SessionFixture.bench, position: 1, reps: 6, pounds: 155),
        ]
        let routine = Routine(
            id: Fixture.id(30),
            name: "Push",
            exercises: [
                RoutineExercise(id: Fixture.id(31), exerciseID: SessionFixture.bench, targetSets: 3, repRange: 5...8)
            ],
            revision: try Fixture.timestamp()
        )

        let planned = routine.plannedSets(
            workoutID: newer,
            lastSessions: [SessionFixture.bench: last],
            revision: try Fixture.timestamp()
        ) { fixture.makeID() }

        #expect(planned.map(\.reps) == [8, 6, 6])
        #expect(planned.map { $0.weight.value(in: .pounds).rounded() } == [135, 155, 155])
        #expect(planned.map(\.position) == [0, 1, 2])
        #expect(planned.allSatisfy { $0.completedAt == nil && $0.workoutID == newer })
    }

    @Test("An exercise never logged starts from the routine's targets")
    mutating func prefillsFromTargets() throws {
        let target = try #require(Weight(95, .pounds))
        let routine = Routine(
            id: Fixture.id(30),
            name: "Pull",
            exercises: [
                RoutineExercise(
                    id: Fixture.id(31),
                    exerciseID: SessionFixture.row,
                    targetSets: 2,
                    repRange: 10...12,
                    targetWeight: target
                ),
                RoutineExercise(id: Fixture.id(32), exerciseID: SessionFixture.bench, targetSets: 1, repRange: 12...15),
            ],
            revision: try Fixture.timestamp()
        )

        let planned = routine.plannedSets(workoutID: newer, lastSessions: [:], revision: try Fixture.timestamp()) {
            fixture.makeID()
        }

        #expect(planned.map(\.reps) == [10, 10, 12])
        #expect(planned.map(\.weight) == [target, target, .zero])
    }
}
