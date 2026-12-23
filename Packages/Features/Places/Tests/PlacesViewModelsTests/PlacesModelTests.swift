import Domain
import DomainTestDoubles
import Foundation
import PlacesViewModels
import Testing

@MainActor
struct PlacesModelTests {
    private let fixture = PlacesFixture()

    private func loadedModel() async -> PlacesModel {
        let model = PlacesModel(dependencies: fixture.dependencies)
        await model.load()
        return model
    }

    /// Adds a place with dumbbells through the form.
    private func add(_ name: String, to model: PlacesModel) async throws -> GymProfile {
        var draft = model.makeDraft(for: nil)
        draft.name = name
        draft.setHas(.dumbbell, true)
        #expect(await model.save(draft))
        return try #require(model.places.last)
    }

    @Test("The first place comes from the setup answers and isn't stored until something changes")
    func defaultFromSetup() async throws {
        let training = TrainingProfile(
            goal: .strength,
            experience: .new,
            weekdays: [.monday],
            tier: .bodyweight,
            hasPullUpBar: true
        )
        let profile = UserProfile(
            id: fixture.ids.make(),
            weightUnit: .pounds,
            training: training,
            revision: await fixture.revisions.next()
        )
        try await fixture.stores.save(profile)

        let model = await loadedModel()

        #expect(model.places.map(\.name) == ["Home"])
        #expect(model.places.first?.equipment == [.bodyweight, .pullUpBar])
        #expect(await fixture.stores.places().isEmpty)
    }

    @Test("Adding a second place stores the default with it")
    func addsPlace() async throws {
        let model = await loadedModel()

        let hotel = try await add(" Hotel ", to: model)

        #expect(hotel.name == "Hotel" && hotel.equipment == [.dumbbell])
        #expect(model.places.map(\.name) == ["Gym", "Hotel"])
        #expect(Set(await fixture.stores.places().map(\.id)) == [GymProfile.defaultID, hotel.id])
    }

    @Test("A place can be renamed and its equipment changed; it needs a name")
    func editsPlace() async throws {
        let model = await loadedModel()
        var draft = model.makeDraft(for: model.places.first)
        draft.setHas(.barbell, false)
        draft.name = " "
        #expect(!draft.canSave)
        #expect(!(await model.save(draft)))

        draft.name = "Garage"
        #expect(await model.save(draft))

        #expect(model.places.map(\.name) == ["Garage"])
        #expect(model.places.first?.equipment.contains(.barbell) == false)
    }

    @Test("Deleting a place removes the versions made for it and nothing else")
    func deletesPlace() async throws {
        let model = await loadedModel()
        let hotel = try await add("Hotel", to: model)
        let push = Routine(
            id: fixture.ids.make(),
            name: "Push",
            exercises: [],
            revision: await fixture.revisions.next()
        )
        let version = Routine(
            id: fixture.ids.make(),
            name: "Push",
            exercises: [],
            gymProfileID: hotel.id,
            versionOf: push.id,
            revision: await fixture.revisions.next()
        )
        try await fixture.stores.save([push, version], days: [])

        #expect(await model.remove(hotel))

        #expect(model.places.map(\.name) == ["Gym"])
        #expect(await fixture.stores.routines() == [push])
        #expect(await fixture.stores.deletedRoutines().map(\.id) == [version.id])
    }

    @Test("The default place can't be deleted, and a failed save changes nothing")
    func refusals() async throws {
        let model = await loadedModel()
        #expect(!(await model.remove(try #require(model.places.first))))

        await fixture.stores.setFailsWrites(true)
        var draft = model.makeDraft(for: nil)
        draft.name = "Hotel"
        #expect(!(await model.save(draft)))
        #expect(model.failure == .saveFailed)
        #expect(model.places.map(\.name) == ["Gym"])
    }
}
