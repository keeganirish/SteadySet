import Domain
import Foundation
import Testing

@testable import RoutinesViewModels

@MainActor
struct RoutineListModelTests {
    private let fixture = RoutinesFixture()

    private func savedRoutine(_ name: String) async throws -> Routine {
        let editor = RoutineEditorModel(editing: nil, dependencies: fixture.dependencies)
        editor.name = name
        editor.add(try fixture.bench)
        _ = await editor.save()
        return try #require(await fixture.stores.routines().first { $0.name == name })
    }

    @Test("Loading lists stored routines by name")
    func loads() async throws {
        _ = try await savedRoutine("Push")
        _ = try await savedRoutine("Legs")
        let list = RoutineListModel(dependencies: fixture.dependencies)

        await list.load()

        #expect(list.week.routines.map(\.name) == ["Legs", "Push"])
        #expect(list.catalog[try fixture.bench.id] != nil)
    }

    @Test("Deleting hides the routine and undo brings it back")
    func deleteAndUndo() async throws {
        let routine = try await savedRoutine("Push")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()

        await list.remove(routine)
        #expect(list.week.routines.isEmpty)
        #expect(await fixture.stores.routines().isEmpty)

        await list.undoDelete()
        #expect(list.week.routines.map(\.id) == [routine.id])
        #expect(list.recentlyDeleted == nil)
    }

    @Test("A delete that can't be saved leaves the routine listed")
    func failedDeleteKeepsRoutine() async throws {
        let routine = try await savedRoutine("Push")
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        await fixture.stores.setFailsWrites(true)

        await list.remove(routine)

        #expect(list.week.routines.map(\.id) == [routine.id])
        #expect(list.failure == .saveFailed)
        #expect(list.recentlyDeleted == nil)
    }
}
