import Domain
import DomainTestDoubles
import Foundation
import Testing

@testable import Backup

struct BackupRecordsTests {
    // Saturday 19 Dec 2026, 09:30:00.250 UTC: the fraction checks set times keep their order.
    private static let nowSeconds: TimeInterval = 1_797_672_600.25
    private static let revisionText = "000000000000001-000000000-00000000-0000-0000-0000-000000000001"
    private let now = Date(timeIntervalSince1970: nowSeconds)
    private let ids = SequentialIDs()

    private static func rule() throws -> ProgressionRule {
        ProgressionRule(
            increaseAfter: 2,
            increment: try #require(Weight(grams: 2_268)),
            deloadAfter: 3,
            deloadPercent: 10
        )
    }

    @Test("Routines keep their schedule, rep range, weights and progression")
    func routine() throws {
        let revision = try #require(HybridTimestamp(encoded: Self.revisionText))
        let rule = try Self.rule()
        let item = RoutineExercise(
            id: ids.make(),
            exerciseID: ids.make(),
            targetSets: 3,
            repRange: 8...12,
            targetWeight: Weight(grams: 61_235),
            rest: .seconds(120),
            progression: rule
        )
        let routine = RoutineRecord(
            Routine(id: ids.make(), name: "Push", exercises: [item], weekdays: [.friday, .monday], revision: revision)
        )

        #expect(routine.weekdays == [Weekday.monday.rawValue, Weekday.friday.rawValue])
        #expect(routine.revision == Self.revisionText)
        let exercise = try #require(routine.exercises.first)
        #expect(
            (exercise.minReps, exercise.maxReps, exercise.targetGrams, exercise.restSeconds) == (8, 12, 61_235, 120)
        )
        #expect(
            exercise.progression
                == ProgressionRecord(increaseAfter: 2, incrementGrams: 2_268, deloadAfter: 3, deloadPercent: 10)
        )
    }

    @Test("The profile keeps its unit, default rest and setup answers")
    func profile() throws {
        let revision = try #require(HybridTimestamp(encoded: Self.revisionText))
        let training = TrainingProfile(
            goal: .strength,
            experience: .new,
            weekdays: [.tuesday],
            tier: .dumbbells,
            hasPullUpBar: true
        )
        let profile = ProfileRecord(
            UserProfile(
                id: ids.make(),
                weightUnit: .kilograms,
                defaultRest: .seconds(150),
                training: training,
                hasFinishedOnboarding: true,
                revision: revision
            )
        )

        #expect((profile.weightUnit, profile.defaultRestSeconds, profile.hasFinishedOnboarding) == ("kg", 150, true))
        #expect(profile.training?.weekdays == [Weekday.tuesday.rawValue])
        #expect(profile.training?.equipment == "dumbbells")
    }

    @Test("A set's exact grams, RPE and completion time survive the JSON round trip")
    func setRoundTrip() throws {
        let revision = try #require(HybridTimestamp(encoded: Self.revisionText))
        let set = WorkoutSet(
            id: ids.make(),
            workoutID: ids.make(),
            exerciseID: ids.make(),
            position: 0,
            reps: 5,
            weight: try #require(Weight(grams: 100_003)),
            rpe: 8.5,
            completedAt: now,
            revision: revision
        )
        let record = SetRecord(set)

        let data = try BackupRecords.encoder.encode(record)

        #expect(try BackupRecords.decoder.decode(SetRecord.self, from: data) == record)
        #expect(record.grams == 100_003 && record.completedAt == now)
    }
}
