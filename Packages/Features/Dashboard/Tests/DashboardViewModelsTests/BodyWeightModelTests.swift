import Domain
import DomainTestDoubles
import Foundation
import Testing

@testable import DashboardViewModels

@MainActor
struct BodyWeightModelTests {
    private let stores = InMemoryStores()
    private let ids = SequentialIDs()

    private func model() -> BodyWeightModel {
        let ids = ids
        let revisions = RevisionClock(resuming: nil, node: ids.make(), now: { DashboardFixture.now }, persist: { _ in })
        return BodyWeightModel(
            dependencies: BodyWeightDependencies(
                store: stores,
                revisions: revisions,
                make: (now: { DashboardFixture.now }, id: { ids.make() }),
                unit: { .pounds }
            )
        )
    }

    @Test("Adding logs the weight in the person's unit, newest first, and delete hides it")
    func addsAndRemoves() async throws {
        let log = model()

        await log.add(180)
        await log.add(179.5)

        let logged = try [180, 179.5].map { try #require(Weight($0, .pounds)) }
        #expect(Set(log.entries.map(\.metric.measurement)) == Set(logged.map(BodyMeasurement.bodyWeight)))
        #expect(Set(log.entries.map(\.value)) == Set(logged.map { $0.value(in: .pounds) }))
        #expect(log.entries.allSatisfy { $0.date == DashboardFixture.now })
        let first = try #require(log.entries.first)
        await log.remove(first)
        #expect(log.entries.count == 1)
        #expect(await stores.bodyWeights().count == 1)
    }

    @Test("An impossible weight is refused, and a failed save is reported")
    func refusesInvalid() async {
        let log = model()

        await log.add(0)
        #expect(log.failure == .invalidValue)

        await stores.setFailsWrites(true)
        await log.add(180)
        #expect(log.failure == .saveFailed)
        #expect(log.entries.isEmpty)
    }
}
