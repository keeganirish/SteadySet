import Domain
import Foundation
import SwiftData
import Testing

@testable import Persistence

final class BodyMetricRepositoryTests {
    // Hours apart is enough to order entries; no calendar day math is involved.
    private static let gap: TimeInterval = 3_600
    private let start = Date(timeIntervalSince1970: 1_797_000_000)
    private let container: ModelContainer
    private var metrics: BodyMetricRepository { BodyMetricRepository(modelContainer: container) }
    private var clock = HybridLogicalClock(node: StoreFixture.id(99))

    init() throws {
        container = try PersistentStore.makeContainer(at: .inMemory)
    }

    private func metric(_ id: UInt8, _ weight: Weight, later steps: Double) -> BodyMetric {
        BodyMetric(
            id: StoreFixture.id(id),
            weight: weight,
            measuredAt: start.addingTimeInterval(steps * Self.gap),
            revision: clock.tick(now: start)
        )
    }

    @Test("Body weights come back newest first, without deleted entries")
    func listsBodyWeights() async throws {
        let older = metric(1, try #require(Weight(80, .kilograms)), later: 0)
        let newer = metric(2, try #require(Weight(79.5, .kilograms)), later: 1)
        var removed = metric(3, try #require(Weight(81, .kilograms)), later: 2)
        for entry in [older, newer, removed] {
            try await metrics.save(entry)
        }

        removed.deletedAt = start
        removed.revision = clock.tick(now: start)
        try await metrics.save(removed)

        #expect(try await metrics.bodyWeights() == [newer, older])
    }
}
