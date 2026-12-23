import Domain
import Foundation
import Testing

@testable import RoutinesViewModels

@MainActor
struct RoutineEditorModelTests {
    private let fixture = RoutinesFixture()

    @Test("A routine needs a name and an exercise before it can be saved")
    func canSaveRules() throws {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)

        editor.name = "  "
        editor.add(try fixture.bench)
        #expect(!editor.canSave)

        editor.name = "Push"
        #expect(editor.canSave)
    }

    @Test("Only an edit that differs from the stored routine counts as a change")
    func tracksChanges() {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        #expect(!editor.hasChanges)

        editor.name = "Push"
        #expect(editor.hasChanges)

        editor.name = ""
        #expect(!editor.hasChanges)
    }

    @Test("Saving stores the trimmed name and the exercises in order")
    func savesRoutine() async throws {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        let squat = try #require(ExerciseLibrary.exercises.last)
        editor.name = " Push "
        editor.add(try fixture.bench)
        editor.add(squat)

        #expect(await editor.save())

        let saved = try #require(await fixture.stores.routines().first)
        #expect(saved.name == "Push")
        #expect(saved.exercises.map(\.exerciseID) == [try fixture.bench.id, squat.id])
    }

    @Test("Editing keeps the routine's identity, so history still links to it")
    func editKeepsID() async throws {
        let creator = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        creator.name = "Push"
        creator.add(try fixture.bench)
        _ = await creator.save()
        let original = try #require(await fixture.stores.routines().first)

        let editor = RoutineEditorModel(editing: original, dependencies: fixture.dependencies)
        editor.name = "Push A"
        #expect(await editor.save())

        #expect(await fixture.stores.routines().map(\.id) == [original.id])
        #expect(await fixture.stores.routines().map(\.name) == ["Push A"])
    }

    @Test("A chosen category is saved, and automatic clears it")
    func choosesCategory() async throws {
        let creator = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        creator.name = "Push"
        creator.add(try fixture.bench)
        creator.category = .fullBody
        #expect(await creator.save())
        let saved = try #require(await fixture.stores.routines().first)
        #expect(saved.category == .fullBody)

        let editor = RoutineEditorModel(editing: saved, dependencies: fixture.dependencies)
        editor.category = nil
        #expect(editor.hasChanges)
        #expect(await editor.save())
        #expect(await fixture.stores.routines().first?.category == nil)
    }

    @Test("Editing keeps what the editor doesn't show, such as the category and place")
    func editKeepsOtherFields() async throws {
        var stored = Routine(
            id: fixture.ids.make(),
            name: "Push",
            exercises: [],
            category: .push,
            gymProfileID: fixture.ids.make(),
            versionOf: fixture.ids.make(),
            revision: await fixture.dependencies.revisions.next()
        )
        let editor = RoutineEditorModel(editing: stored, dependencies: fixture.dependencies)
        editor.add(try fixture.bench)

        #expect(await editor.save())

        let saved = try #require(await fixture.stores.routines().first)
        stored.exercises = editor.entries
        stored.revision = saved.revision
        #expect(saved == stored)
    }

    @Test("Starting weights are optional per exercise and saved in the person's unit")
    func startingWeights() async throws {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        editor.name = "Push"
        editor.add(try fixture.bench)
        editor.add(try fixture.bench)
        let known = try #require(editor.entries.first?.id)

        editor.setStartingWeight(135, for: known)
        _ = await editor.save()

        let saved = try #require(await fixture.stores.routines().first)
        #expect(saved.exercises.map(\.targetWeight) == [Weight(135, .pounds), nil])
    }

    @Test("A weight out of range is reported and not applied; clearing removes it")
    func invalidStartingWeight() throws {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        editor.add(try fixture.bench)
        let entry = try #require(editor.entries.first?.id)
        editor.setStartingWeight(95, for: entry)

        editor.setStartingWeight(-5, for: entry)
        #expect(editor.failure == .invalidValue)
        #expect(editor.entries.first?.targetWeight == Weight(95, .pounds))

        editor.setStartingWeight(nil, for: entry)
        #expect(editor.entries.first?.targetWeight == nil)
    }

    @Test("A failed save is reported and nothing is stored")
    func reportsSaveFailure() async throws {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        editor.name = "Push"
        editor.add(try fixture.bench)
        await fixture.stores.setFailsWrites(true)

        #expect(!(await editor.save()))

        #expect(editor.failure == .saveFailed)
        #expect(await fixture.stores.routines().isEmpty)
    }

    @Test("Reordering moves entries the way a list drag reports it")
    func reorders() throws {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        let picks = Array(ExerciseLibrary.exercises.prefix(3))
        picks.forEach(editor.add)

        editor.moveEntries(from: [0], to: 3)

        #expect(editor.entries.map(\.exerciseID) == [picks[1].id, picks[2].id, picks[0].id])
    }

    @Test("Removing drops only the chosen entries")
    func removes() {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        let picks = Array(ExerciseLibrary.exercises.prefix(3))
        picks.forEach(editor.add)

        editor.removeEntries(at: [1])

        #expect(editor.entries.map(\.exerciseID) == [picks[0].id, picks[2].id])
    }

    @Test("Rest starts at the exercise's default and moves in steps, never below zero")
    func adjustsRest() async throws {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        await editor.load()
        let bench = try fixture.bench
        editor.add(bench)
        let entry = try #require(editor.entries.first)
        let defaultRest = try #require(bench.defaultRest)

        editor.adjustRest(of: entry.id, longer: true)
        #expect(editor.entries.first?.rest == defaultRest + RoutineExercise.restAdjustment)

        for _ in 0..<100 {
            editor.adjustRest(of: entry.id, longer: false)
        }
        #expect(editor.entries.first?.rest == .zero)
    }
}
