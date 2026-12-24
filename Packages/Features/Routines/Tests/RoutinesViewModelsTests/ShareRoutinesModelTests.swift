import Domain
import Foundation
import Testing

@testable import RoutinesViewModels

@MainActor
struct ShareRoutinesModelTests {
    private let fixture = RoutinesFixture()

    @Test("Sharing the week starts with every planned routine chosen, in day order")
    func wholeWeek() async throws {
        let list = try await loadedList([("Pull", [.wednesday]), ("Arms", []), ("Push", [.monday, .friday])])

        let share = list.makeShare(of: nil)

        #expect(share.planned.map(\.shared.name) == ["Push", "Pull"])
        #expect(share.saved.map(\.shared.name) == ["Arms"])
        #expect(try sent(by: share).map(\.name) == ["Push", "Pull"])
        #expect(try sent(by: share).map(\.weekdays) == [[.monday, .friday], [.wednesday]])
    }

    @Test("Sharing one routine starts with only that one, and the link follows the choice")
    func oneRoutine() async throws {
        let list = try await loadedList([("Push", [.monday]), ("Arms", [])])
        let arms = try #require(list.week.routines.first { $0.name == "Arms" })
        let share = list.makeShare(of: arms)

        #expect(try sent(by: share).map(\.name) == ["Arms"])
        share.toggle(try #require(share.planned.first).id)

        #expect(try sent(by: share).map(\.name) == ["Push", "Arms"])
        for id in share.selection { share.toggle(id) }

        #expect(share.result == nil)
    }

    @Test("Versions for a place and routines without exercises aren't offered")
    func leavesOutVersions() async throws {
        let bench = try fixture.bench
        let push = await routine("Push", exercises: [bench])
        var hotel = await routine("Push at Hotel", exercises: [bench])
        hotel.versionOf = push.id
        try await fixture.stores.save([push, hotel, await routine("Empty", exercises: [])], days: [])
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()

        #expect(list.makeShare(of: nil).saved.map(\.shared.name) == ["Push"])
    }

    private func sent(by share: ShareRoutinesModel) throws -> [SharedRoutine] {
        let url = try #require(try share.result?.get())
        return try RoutinesFixture.shareLink.workouts(in: url).routines
    }

    private func loadedList(_ routines: [(name: String, days: [Weekday])]) async throws -> RoutineListModel {
        let bench = try fixture.bench
        var saved: [Routine] = []
        for (name, _) in routines { saved.append(await routine(name, exercises: [bench])) }
        let revision = await fixture.dependencies.revisions.next()
        let days = zip(saved, routines).flatMap { routine, plan in
            plan.days.map { PlannedDay(weekday: $0, routineID: routine.id, revision: revision) }
        }
        try await fixture.stores.save(saved, days: days)
        let list = RoutineListModel(dependencies: fixture.dependencies)
        await list.load()
        return list
    }

    private func routine(_ name: String, exercises: [Exercise]) async -> Routine {
        Routine(
            id: fixture.ids.make(),
            name: name,
            exercises: exercises.map {
                RoutineExercise(id: fixture.ids.make(), exerciseID: $0.id, targetSets: 3, repRange: 8...12)
            },
            revision: await fixture.dependencies.revisions.next()
        )
    }
}
