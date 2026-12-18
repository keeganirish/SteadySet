import Domain
import Foundation
import Testing

struct ExerciseLibraryTests {
    @Test("Built-in IDs are unique, so no two exercises share history")
    func idsAreUnique() {
        let ids = ExerciseLibrary.exercises.map(\.id)

        #expect(Set(ids).count == ids.count)
    }

    @Test("Every built-in passes the same validation as the person's own exercises")
    func builtInsAreValid() throws {
        for exercise in ExerciseLibrary.exercises {
            try exercise.validate()
        }
    }

    @Test("Any stored revision beats a built-in, so a changed built-in always wins")
    func storedRevisionWins() throws {
        let builtIn = try #require(ExerciseLibrary.exercises.first)
        var changed = builtIn
        changed.defaultRest = .seconds(45)
        changed.revision = try Fixture.timestamp()

        #expect(builtIn.merged(with: changed) == changed)
    }

    @Test("Merging puts changed built-ins in place and the person's exercises after, by name")
    func mergeOrder() throws {
        let builtIn = try #require(ExerciseLibrary.exercises.last)
        var changed = builtIn
        changed.defaultRest = .seconds(30)
        let squat = Exercise(
            id: Fixture.id(1),
            name: "Zercher Squat",
            muscleGroup: .quadriceps,
            equipment: .barbell,
            revision: try Fixture.timestamp()
        )
        let curl = Exercise(
            id: Fixture.id(2),
            name: "Cable Curl",
            muscleGroup: .biceps,
            equipment: .cable,
            revision: try Fixture.timestamp()
        )

        let merged = ExerciseLibrary.merged(with: [squat, changed, curl])

        #expect(merged.count == ExerciseLibrary.exercises.count + 2)
        #expect(merged[ExerciseLibrary.exercises.count - 1] == changed)
        #expect(merged.suffix(2).map(\.name) == ["Cable Curl", "Zercher Squat"])
    }

    @Test("Only library IDs count as built-in")
    func recognisesBuiltIns() throws {
        let builtIn = try #require(ExerciseLibrary.exercises.first)

        #expect(ExerciseLibrary.contains(builtIn.id))
        #expect(!ExerciseLibrary.contains(Fixture.id(1)))
    }
}

struct ExerciseCatalogTests {
    @Test("Adding a new exercise appends it; adding a known one replaces it in place")
    func adding() throws {
        let first = try #require(ExerciseLibrary.exercises.first)
        var renamed = first
        renamed.defaultRest = .seconds(60)
        let custom = Exercise(
            id: Fixture.id(1),
            name: "Sled Push",
            muscleGroup: .quadriceps,
            equipment: .machine,
            revision: try Fixture.timestamp()
        )
        let catalog = ExerciseCatalog([first])

        #expect(catalog.adding(custom).all == [first, custom])
        #expect(catalog.adding(renamed).all == [renamed])
        #expect(catalog.adding(custom)[custom.id] == custom)
    }
}
