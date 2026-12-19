import Domain
import Foundation
import Testing

@testable import RoutinesViewModels

@MainActor
struct ExercisePickerModelTests {
    private let fixture = RoutinesFixture()

    @Test("Search matches part of a name regardless of case")
    func searches() async {
        let picker = ExercisePickerModel(dependencies: fixture.dependencies)
        await picker.load()

        picker.query = "CURL"

        let names = picker.sections.flatMap(\.exercises).map(\.name)
        #expect(!names.isEmpty)
        #expect(names.allSatisfy { $0.localizedStandardContains("curl") })
    }

    @Test("Equipment filter keeps groups in body order and drops empty ones")
    func filtersByEquipment() async {
        let picker = ExercisePickerModel(dependencies: fixture.dependencies)
        await picker.load()

        picker.equipment = .kettlebell

        #expect(picker.sections.map(\.muscleGroup) == [.fullBody])
    }

    @Test("A created exercise is stored and immediately pickable")
    func createsExercise() async throws {
        let picker = ExercisePickerModel(dependencies: fixture.dependencies)
        await picker.load()

        let created = try #require(
            await picker.create(name: " Sled Push ", muscleGroup: .quadriceps, equipment: .machine)
        )
        picker.query = "sled"

        #expect(created.name == "Sled Push")
        #expect(await fixture.stores.exercises() == [created])
        #expect(picker.sections.flatMap(\.exercises) == [created])
    }

    @Test("A blank name is rejected and reported")
    func rejectsBlankName() async {
        let picker = ExercisePickerModel(dependencies: fixture.dependencies)

        #expect(await picker.create(name: " ", muscleGroup: .core, equipment: .bodyweight) == nil)
        #expect(picker.failure == .saveFailed)
    }

    @Test("An edited exercise keeps its ID, is stored and shows its new details")
    func editsExercise() async throws {
        let picker = ExercisePickerModel(dependencies: fixture.dependencies)
        await picker.load()
        let created = try #require(await picker.create(name: "Sled", muscleGroup: .quadriceps, equipment: .machine))

        let edited = try #require(
            await picker.update(created, name: " Sled Push ", muscleGroup: .fullBody, equipment: .bodyweight)
        )
        picker.query = "sled"

        #expect(edited.id == created.id && edited.revision > created.revision)
        #expect(await fixture.stores.exercises() == [edited])
        #expect(picker.sections.flatMap(\.exercises).map(\.name) == ["Sled Push"])
        #expect(picker.isOwn(edited))
    }

    @Test("Built-in exercises aren't the person's own")
    func builtInsAreNotOwn() async throws {
        let picker = ExercisePickerModel(dependencies: fixture.dependencies)
        await picker.load()

        let builtIn = try #require(picker.sections.first?.exercises.first)

        #expect(!picker.isOwn(builtIn))
    }
}
