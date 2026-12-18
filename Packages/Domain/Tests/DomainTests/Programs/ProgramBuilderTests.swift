import Domain
import Foundation
import Testing

struct ProgramBuilderTests {
    private static let dayCounts = 1...6
    private static let library = Dictionary(uniqueKeysWithValues: ExerciseLibrary.exercises.map { ($0.id, $0) })

    /// Every goal, experience and day count in a full gym.
    private static let requests: [TrainingProfile] = TrainingGoal.allCases.flatMap { goal in
        TrainingExperience.allCases.flatMap { experience in
            dayCounts.map { request(goal, experience, days: $0) }
        }
    }

    private static func request(
        _ goal: TrainingGoal,
        _ experience: TrainingExperience,
        days: Int
    ) -> TrainingProfile {
        TrainingProfile(goal: goal, experience: experience, weekdays: Set(Weekday.allCases.prefix(days)))
    }

    private static func plan(_ request: TrainingProfile) -> [PlannedRoutine] {
        var next: UInt8 = 0
        return ProgramBuilder.plan(for: request) {
            next += 1
            return Fixture.id(next)
        }
    }

    private static func describe(_ request: TrainingProfile) -> String {
        "\(request.goal) \(request.experience) \(request.weekdays.count) days"
    }

    private static func names(_ routine: PlannedRoutine) -> [String] {
        routine.exercises.compactMap { library[$0.exerciseID]?.name }
    }

    @Test("Each training day gets exactly one routine")
    func coversEachDayOnce() {
        for request in Self.requests {
            let routines = Self.plan(request)
            let days = routines.flatMap(\.weekdays)

            #expect(Set(days) == request.weekdays, "\(Self.describe(request))")
            #expect(days.count == request.weekdays.count, "\(Self.describe(request))")
            #expect(routines.allSatisfy { !$0.exercises.isEmpty }, "\(Self.describe(request))")
        }
    }

    @Test("Every exercise is a valid built-in")
    func exercisesAreBuiltIns() throws {
        for request in Self.requests {
            for exercise in Self.plan(request).flatMap(\.exercises) {
                #expect(ExerciseLibrary.contains(exercise.exerciseID), "\(Self.describe(request))")
                try exercise.validate()
            }
        }
    }

    @Test("Athletic lower days open with jumps and end with kettlebell swings")
    func athleticAddsPower() throws {
        let gym = Self.plan(Self.request(.athletic, .experienced, days: 4))
        let lower = try #require(gym.first { $0.day == .lowerA })
        let upper = try #require(gym.first { $0.day == .upperA })

        #expect(Self.names(lower).prefix(2) == ["Box Jump", "Broad Jump"])
        #expect(Self.names(lower).last == "Kettlebell Swing")
        #expect(!Self.names(upper).contains("Box Jump"))
    }

    @Test("A full gym picks lifts by goal and experience")
    func gymLiftsFollowGoal() {
        let newMuscle = Self.plan(Self.request(.muscle, .new, days: 3)).flatMap(Self.names)
        let strength = Self.plan(Self.request(.strength, .new, days: 3)).flatMap(Self.names)

        #expect(newMuscle.contains("Leg Press"))
        #expect(!newMuscle.contains("Barbell Back Squat"))
        #expect(strength.contains("Barbell Back Squat"))
        #expect(strength.contains("Deadlift"))
        #expect(strength.contains("Barbell Row"))
    }
}
