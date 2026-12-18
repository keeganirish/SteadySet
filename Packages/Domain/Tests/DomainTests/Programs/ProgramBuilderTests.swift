import Domain
import Foundation
import Testing

struct ProgramBuilderTests {
    private static let dayCounts = 1...6
    private static let library = Dictionary(uniqueKeysWithValues: ExerciseLibrary.exercises.map { ($0.id, $0) })

    /// Every goal, experience, equipment tier, pull-up bar option and day count.
    private static let requests: [TrainingProfile] = TrainingGoal.allCases.flatMap { goal in
        TrainingExperience.allCases.flatMap { experience in
            EquipmentTier.allCases.flatMap { tier in
                dayCounts.flatMap { days in
                    [false, true].map { bar in
                        request(goal, experience, tier, days: days, bar: bar)
                    }
                }
            }
        }
    }

    private static func request(
        _ goal: TrainingGoal,
        _ experience: TrainingExperience,
        _ tier: EquipmentTier,
        days: Int,
        bar: Bool = false
    ) -> TrainingProfile {
        TrainingProfile(
            goal: goal,
            experience: experience,
            weekdays: Set(Weekday.allCases.prefix(days)),
            tier: tier,
            hasPullUpBar: bar
        )
    }

    private static func plan(_ request: TrainingProfile) -> [PlannedRoutine] {
        var next: UInt8 = 0
        return ProgramBuilder.plan(for: request) {
            next += 1
            return Fixture.id(next)
        }
    }

    private static func describe(_ request: TrainingProfile) -> String {
        let bar = request.hasPullUpBar ? "with bar" : "no bar"
        return "\(request.goal) \(request.experience) \(request.tier) \(request.weekdays.count) days \(bar)"
    }

    /// The library tags the deadlift as a back exercise, but it loads the hips as much as the back.
    private static func trains(_ group: Set<MuscleGroup>, _ exerciseID: UUID) -> Bool {
        guard let exercise = library[exerciseID] else { return false }
        return group.contains(exercise.muscleGroup) || (exercise.name == "Deadlift" && group.contains(.hamstrings))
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

    @Test("Every exercise is a valid built-in the chosen equipment allows")
    func exercisesFitEquipment() throws {
        for request in Self.requests {
            var allowed = request.tier.equipment
            if request.hasPullUpBar { allowed.insert(.pullUpBar) }
            for exercise in Self.plan(request).flatMap(\.exercises) {
                let builtIn = try #require(Self.library[exercise.exerciseID], "\(Self.describe(request))")
                #expect(allowed.contains(builtIn.equipment), "\(builtIn.name) for \(Self.describe(request))")
                try exercise.validate()
            }
        }
    }

    @Test("From two days a week, each major muscle group gets the minimum weekly sets")
    func majorMusclesGetWeeklySets() {
        let groups: [Set<MuscleGroup>] = [[.chest], [.back], [.quadriceps], [.hamstrings, .glutes]]
        let minimumWeeklySets = 4
        for request in Self.requests where request.weekdays.count > 1 {
            let routines = Self.plan(request)
            for group in groups {
                let sets = routines.reduce(0) { total, routine in
                    let perSession = routine.exercises
                        .filter { Self.trains(group, $0.exerciseID) }
                        .reduce(0) { $0 + $1.targetSets }
                    return total + perSession * routine.weekdays.count
                }
                #expect(sets >= minimumWeeklySets, "\(group) got \(sets) for \(Self.describe(request))")
            }
        }
    }

    @Test("Athletic lower days open with jumps, and a full gym adds kettlebell swings")
    func athleticAddsPower() throws {
        let gym = Self.plan(Self.request(.athletic, .experienced, .fullGym, days: 4))
        let home = Self.plan(Self.request(.athletic, .experienced, .bodyweight, days: 4))
        let lower = try #require(gym.first { $0.day == .lowerA })
        let upper = try #require(gym.first { $0.day == .upperA })

        #expect(Self.names(lower).prefix(2) == ["Box Jump", "Broad Jump"])
        #expect(Self.names(lower).last == "Kettlebell Swing")
        #expect(!Self.names(upper).contains("Box Jump"))
        #expect(!home.flatMap(Self.names).contains("Kettlebell Swing"))
    }

    @Test("A full gym picks lifts by goal and experience")
    func gymLiftsFollowGoal() {
        let newMuscle = Self.plan(Self.request(.muscle, .new, .fullGym, days: 3)).flatMap(Self.names)
        let strength = Self.plan(Self.request(.strength, .new, .fullGym, days: 3)).flatMap(Self.names)

        #expect(newMuscle.contains("Leg Press"))
        #expect(!newMuscle.contains("Barbell Back Squat"))
        #expect(strength.contains("Barbell Back Squat"))
        #expect(strength.contains("Deadlift"))
        #expect(strength.contains("Barbell Row"))
    }

    @Test("A pull-up bar at home adds pull-ups")
    func pullUpBarAddsPullUps() {
        let withBar = Self.plan(Self.request(.muscle, .experienced, .dumbbells, days: 4, bar: true))
        let without = Self.plan(Self.request(.muscle, .experienced, .dumbbells, days: 4))

        #expect(withBar.flatMap(Self.names).contains("Pull-Up"))
        #expect(withBar.flatMap(Self.names).contains("Hanging Leg Raise"))
        #expect(!without.flatMap(Self.names).contains("Pull-Up"))
    }

    @Test("New lifters do fewer sets of the same exercises")
    func newLiftersDoFewerSets() {
        for goal in TrainingGoal.allCases {
            let new = Self.plan(Self.request(goal, .new, .fullGym, days: 3)).flatMap(\.exercises)
            let experienced = Self.plan(Self.request(goal, .experienced, .fullGym, days: 3)).flatMap(\.exercises)
            let newSets = new.reduce(0) { $0 + $1.targetSets }
            let experiencedSets = experienced.reduce(0) { $0 + $1.targetSets }

            #expect(newSets < experiencedSets, "\(goal)")
        }
    }
}
