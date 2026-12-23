import Domain
import Foundation
import Testing

struct WeekAutofillTests {
    private static let catalog = ExerciseCatalog(ExerciseLibrary.exercises)
    private static let gym = EquipmentTier.fullGym.equipment
    private static let mondayWednesdayFriday: Set<Weekday> = [.monday, .wednesday, .friday]

    private enum Lifts {
        static let push = ["Barbell Bench Press", "Overhead Press", "Triceps Pushdown"]
        static let pull = ["Barbell Row", "Lat Pulldown", "Barbell Curl"]
        static let legs = ["Barbell Back Squat", "Romanian Deadlift", "Lying Leg Curl", "Standing Calf Raise"]
        static let upper = ["Barbell Bench Press", "Barbell Row", "Overhead Press", "Lat Pulldown"]
        static let fullBody = ["Barbell Back Squat", "Barbell Bench Press", "Barbell Row"]
        static let arms = ["Barbell Curl", "Triceps Pushdown", "Hammer Curl"]
    }

    /// A routine of 3 sets each of the built-in exercises `names`; its ID ends in `number`.
    private static func routine(_ number: UInt8, _ names: [String]) throws -> Routine {
        let exercises = try names.map { name in
            let exercise = try #require(catalog.all.first { $0.name == name }, "\(name)")
            return RoutineExercise(id: exercise.id, exerciseID: exercise.id, targetSets: 3, repRange: 8...10)
        }
        return Routine(
            id: Fixture.id(number),
            name: "Routine \(number)",
            exercises: exercises,
            revision: try Fixture.timestamp()
        )
    }

    private static func week(
        _ routines: [Routine],
        on weekdays: Set<Weekday>,
        equipment: Set<Equipment> = gym
    ) -> [AutofilledDay] {
        let profile = TrainingProfile(
            goal: .muscle,
            experience: .new,
            weekdays: weekdays,
            tier: .fullGym,
            hasPullUpBar: true
        )
        return WeekAutofill.week(from: routines, for: profile, equipment: equipment, catalog: catalog)
    }

    private static func chosen(_ week: [AutofilledDay]) -> [UUID?] {
        week.map { $0.routineID }
    }

    @Test("Push, pull and legs routines fill three days in split order")
    func fillsPushPullLegs() throws {
        let routines = [
            try Self.routine(1, Lifts.legs), try Self.routine(2, Lifts.push), try Self.routine(3, Lifts.pull),
        ]

        let week = Self.week(routines, on: Self.mondayWednesdayFriday)

        #expect(week.map(\.weekday) == [.monday, .wednesday, .friday])
        #expect(week.map(\.day) == [.push, .pull, .legs])
        #expect(Self.chosen(week) == [Fixture.id(2), Fixture.id(3), Fixture.id(1)])
    }

    @Test("Full body wins over push, pull and legs when both fill three days, since it trains muscles twice")
    func prefersTrainingMusclesTwice() throws {
        let routines = [
            try Self.routine(1, Lifts.push), try Self.routine(2, Lifts.pull), try Self.routine(3, Lifts.legs),
            try Self.routine(4, Lifts.fullBody),
        ]

        let week = Self.week(routines, on: Self.mondayWednesdayFriday)

        #expect(Self.chosen(week) == Array(repeating: Fixture.id(4), count: 3))
    }

    @Test("Two routines for the same kind of day take turns")
    func similarRoutinesTakeTurns() throws {
        let routines = [
            try Self.routine(1, Lifts.upper), try Self.routine(2, Lifts.legs),
            try Self.routine(3, Lifts.upper + ["Barbell Curl"]), try Self.routine(4, Lifts.legs + ["Leg Press"]),
        ]

        let week = Self.week(routines, on: [.monday, .tuesday, .thursday, .friday])

        #expect(Set(Self.chosen(week)) == Set((1...4).map { Fixture.id($0) }))
    }

    @Test("A day no routine suits stays open")
    func leavesGaps() throws {
        let routines = [
            try Self.routine(1, Lifts.push), try Self.routine(2, Lifts.pull), try Self.routine(3, Lifts.arms),
        ]

        let week = Self.week(routines, on: Self.mondayWednesdayFriday)

        #expect(week.first { $0.day == .legs }?.routineID == nil)
        #expect(Self.chosen(week).compactMap(\.self) == [Fixture.id(1), Fixture.id(2)])
    }

    @Test("With nothing saved, every day is open on the preset plan's split")
    func emptyLibraryLeavesPresetSplit() {
        let week = Self.week([], on: Self.mondayWednesdayFriday)

        #expect(week.map(\.day) == [.fullBodyA, .fullBodyB, .fullBodyC])
        #expect(week.allSatisfy { $0.routineID == nil })
    }

    @Test("Routines needing missing equipment are left out, and bodyweight never counts as missing")
    func respectsEquipment() throws {
        let barbell = try Self.routine(1, Lifts.fullBody)
        let bodyweight = try Self.routine(2, ["Bodyweight Squat", "Push-Up", "Inverted Row"])

        let week = Self.week([barbell, bodyweight], on: [.monday], equipment: [.dumbbell])

        #expect(Self.chosen(week) == [Fixture.id(2)])
    }

    @Test("Every day count gets one entry per training day, in calendar order")
    func coversEveryDayCount() throws {
        let routines = [try Self.routine(1, Lifts.upper), try Self.routine(2, Lifts.legs)]
        for count in 0...Weekday.allCases.count {
            let weekdays = Array(Weekday.allCases.prefix(count))

            #expect(Self.week(routines, on: Set(weekdays)).map(\.weekday) == weekdays)
        }
    }

    @Test("Every preset plan, once saved, fills its own week", arguments: TrainingGoal.allCases, EquipmentTier.allCases)
    func refillsPresetPlans(goal: TrainingGoal, tier: EquipmentTier) throws {
        let revision = try Fixture.timestamp()
        for count in 1...Weekday.allCases.count {
            let profile = TrainingProfile(
                goal: goal,
                experience: .experienced,
                weekdays: Set(Weekday.allCases.prefix(count)),
                tier: tier,
                hasPullUpBar: false
            )
            var next: UInt8 = 0
            let makeID = {
                next += 1
                return Fixture.id(next)
            }
            let saved = ProgramBuilder.plan(for: profile, makeID: makeID).map {
                Routine(id: makeID(), name: $0.day.rawValue, exercises: $0.exercises, revision: revision)
            }

            let week = WeekAutofill.week(from: saved, for: profile, equipment: tier.equipment, catalog: Self.catalog)

            #expect(week.filter { $0.routineID == nil }.map(\.day) == [], "\(count) days")
        }
    }
}
