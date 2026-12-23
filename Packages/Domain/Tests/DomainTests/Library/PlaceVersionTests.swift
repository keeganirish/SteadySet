import Domain
import Foundation
import Testing

struct PlaceVersionTests {
    private let catalog = ExerciseCatalog(ExerciseLibrary.exercises)

    private func exercise(_ name: String) throws -> Exercise {
        try #require(catalog.all.first { $0.name == name })
    }

    private func routine(_ names: [String]) throws -> Routine {
        var routine = try Fixture.routine(1)
        routine.exercises = try names.enumerated().map { index, name in
            RoutineExercise(
                id: Fixture.id(UInt8(index)),
                exerciseID: try exercise(name).id,
                targetSets: 4,
                repRange: 5...8,
                targetWeight: Weight(grams: 60_000),
                rest: .seconds(200)
            )
        }
        return routine
    }

    private func place(_ equipment: Set<Equipment>) throws -> GymProfile {
        GymProfile(id: Fixture.id(9), name: "Hotel", equipment: equipment, revision: try Fixture.timestamp())
    }

    private func suggestion(for names: [String], with equipment: Set<Equipment>) throws -> PlaceVersion {
        PlaceVersion(of: try routine(names), at: try place(equipment), in: catalog)
    }

    @Test(
        "The first suggestion is the most similar exercise the place has equipment for",
        arguments: [
            ("Barbell Bench Press", "Dumbbell Bench Press"),
            ("Romanian Deadlift", "Dumbbell Romanian Deadlift"),
            ("Barbell Back Squat", "Goblet Squat"),
            ("Overhead Press", "Dumbbell Shoulder Press"),
            ("Barbell Curl", "Dumbbell Curl"),
            ("Standing Calf Raise", "Single-Leg Calf Raise"),
        ]
    )
    func mostSimilar(original: String, replacement: String) throws {
        let version = try suggestion(for: [original], with: [.dumbbell])

        let suggested = try #require(version.replacements.first)

        #expect(suggested.choice == (try exercise(replacement).id))
        #expect(suggested.options.first?.id == suggested.choice)
    }

    @Test("Exercises the place has equipment for stay, and none is suggested twice")
    func noDuplicates() throws {
        let names = ["Dumbbell Bench Press", "Barbell Bench Press", "Cable Crossover", "Push-Up"]
        let version = try suggestion(for: names, with: [.dumbbell])
        let choices = version.replacements.compactMap(\.choice)

        #expect(version.replacements.map(\.entry.exerciseID) == (try names[1...2].map { try exercise($0).id }))
        #expect(Set(choices).count == 2)
        #expect(!choices.contains(try exercise("Dumbbell Bench Press").id))
    }

    @Test("The version keeps sets and reps, but a replacement drops the original's weight and rest")
    func savedVersion() throws {
        let version = try suggestion(for: ["Barbell Curl", "Hammer Curl"], with: [.dumbbell])
        var nextID: UInt8 = 100
        let saved = version.routine(
            makeID: {
                nextID += 1
                return Fixture.id(nextID)
            },
            revision: try Fixture.timestamp()
        )

        #expect(saved.versionOf == version.original.id && saved.gymProfileID == version.place.id)
        #expect(saved.exercises.map(\.targetSets) == [4, 4])
        #expect(saved.exercises.map(\.targetWeight) == [nil, Weight(grams: 60_000)])
        #expect(saved.exercises.map(\.rest) == [nil, .seconds(200)])
        #expect(Set(saved.exercises.map(\.id)).isDisjoint(with: version.original.exercises.map(\.id)))
    }

    @Test("An exercise without a match is left out")
    func noMatch() throws {
        let version = try suggestion(for: ["Barbell Curl", "Push-Up"], with: [])

        #expect(version.replacements.map(\.choice) == [nil])
        #expect(version.hasExercises)
        #expect(!(try suggestion(for: ["Barbell Curl"], with: [])).hasExercises)
        #expect(version.routine(makeID: { Fixture.id(1) }, revision: try Fixture.timestamp()).exercises.count == 1)
    }
}
