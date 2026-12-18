import Foundation
import SwiftData
import Testing

@testable import Persistence

@MainActor
struct PersistentStoreTests {
    private let setID = StoreFixture.setID
    private let workoutID = StoreFixture.workoutID
    private let exerciseID = StoreFixture.exerciseID
    private let revision = StoreFixture.revision

    @Test("A saved set can be read back after the context is recreated")
    func persistsAcrossContexts() throws {
        let container = try PersistentStore.makeContainer(at: .inMemory)
        let writer = ModelContext(container)
        writer.insert(
            WorkoutSetEntity(
                id: setID,
                workoutID: workoutID,
                exerciseID: exerciseID,
                kind: "working",
                revision: revision
            )
        )
        try writer.save()

        let reader = ModelContext(container)
        let stored = try reader.fetch(FetchDescriptor<WorkoutSetEntity>())

        #expect(stored.map(\.id) == [setID])
    }

    @Test("Saving the same set twice, as a retried sync pull would, keeps one row")
    func uniqueIDUpserts() throws {
        let container = try PersistentStore.makeContainer(at: .inMemory)
        let context = ModelContext(container)
        context.insert(
            WorkoutSetEntity(
                id: setID,
                workoutID: workoutID,
                exerciseID: exerciseID,
                kind: "working",
                revision: revision
            )
        )
        try context.save()

        context.insert(
            WorkoutSetEntity(
                id: setID,
                workoutID: workoutID,
                exerciseID: exerciseID,
                kind: "working",
                revision: revision
            )
        )
        try context.save()

        #expect(try context.fetchCount(FetchDescriptor<WorkoutSetEntity>()) == 1)
    }
}
