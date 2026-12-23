import Domain
import Foundation
import Testing

struct RoutineLibraryTests {
    private let catalog = ExerciseCatalog(ExerciseLibrary.exercises)

    private func routine(_ exercises: [(name: String, sets: Int)], id byte: UInt8 = 1) throws -> Routine {
        var routine = try Fixture.routine(byte)
        routine.exercises = try exercises.enumerated().map { index, item in
            let exercise = try #require(catalog.all.first { $0.name == item.name })
            return RoutineExercise(
                id: Fixture.id(UInt8(index)),
                exerciseID: exercise.id,
                targetSets: item.sets,
                repRange: 8...12
            )
        }
        return routine
    }

    @Test(
        "Preset workouts are filed under the heading their name suggests",
        arguments: TrainingGoal.allCases,
        1...6
    )
    func presets(goal: TrainingGoal, days: Int) throws {
        let expected: [(prefix: String, category: RoutineCategory)] = [
            ("full", .fullBody), ("upper", .upperBody), ("lower", .lowerBody),
            ("push", .push), ("pull", .pull), ("legs", .lowerBody),
        ]
        let profile = TrainingProfile(
            goal: goal,
            experience: .experienced,
            weekdays: Set(Weekday.allCases.prefix(days)),
            tier: .fullGym,
            hasPullUpBar: false
        )

        for planned in ProgramBuilder.plan(for: profile, makeID: { Fixture.id(1) }) {
            var routine = try Fixture.routine(1)
            routine.exercises = planned.exercises
            let category = expected.first { planned.day.rawValue.hasPrefix($0.prefix) }?.category

            #expect(routine.resolvedCategory(in: catalog) == category, "\(planned.day)")
        }
    }

    @Test("Core work doesn't change the heading, and arms of both kinds are an upper body day")
    func mixedWork() throws {
        let push = try routine([("Barbell Bench Press", 3), ("Cable Crunch", 5)])
        let arms = try routine([("Barbell Curl", 3), ("Triceps Pushdown", 3)])

        #expect(push.resolvedCategory(in: catalog) == .push)
        #expect(arms.resolvedCategory(in: catalog) == .upperBody)
    }

    @Test("Swings alone are a full body day; core alone, or no exercises, is other")
    func withoutClearRegion() throws {
        #expect(try routine([("Kettlebell Swing", 5)]).resolvedCategory(in: catalog) == .fullBody)
        #expect(try routine([("Cable Crunch", 3)]).resolvedCategory(in: catalog) == .other)
        #expect(try routine([]).resolvedCategory(in: catalog) == .other)
    }

    @Test("The person's own choice wins over the muscles")
    func chosenCategory() throws {
        var bench = try routine([("Barbell Bench Press", 3)])
        bench.category = .other

        #expect(bench.resolvedCategory(in: catalog) == .other)
    }

    @Test("Groups follow the headings' order, with the requested one first and none empty")
    func groups() throws {
        let push = try routine([("Barbell Bench Press", 3)], id: 1)
        let pull = try routine([("Barbell Row", 3)], id: 2)
        let legs = try routine([("Barbell Back Squat", 3)], id: 3)
        let week = WeekPlan(routines: [legs, pull, push], days: [])

        #expect(week.groups(in: catalog).map(\.category) == [.push, .pull, .lowerBody])
        let startingWithLegs = week.groups(in: catalog, startingWith: .lowerBody)
        #expect(startingWithLegs.map(\.category) == [.lowerBody, .push, .pull])
        #expect(startingWithLegs.first?.routines.map(\.id) == [legs.id])
    }
}
