import Domain
import Foundation
import Testing

struct RevisionClockTests {
    private let start = Date(timeIntervalSince1970: 1_797_000_000)

    @Test("Revisions keep increasing when the device clock goes back")
    func survivesClockGoingBack() async {
        let earlier = start.addingTimeInterval(-60)
        let first = await RevisionClock(
            resuming: nil,
            node: Fixture.id(1),
            now: { [start] in start },
            persist: { _ in }
        )
        .next()

        let resumed = RevisionClock(resuming: first, node: Fixture.id(1), now: { earlier }, persist: { _ in })

        #expect(await resumed.next() > first)
    }

    @Test("Every issued revision is handed to persistence")
    func persistsEachRevision() async {
        let persisted = Persisted()
        let clock = RevisionClock(
            resuming: nil,
            node: Fixture.id(1),
            now: { [start] in start },
            persist: { persisted.value = $0 }
        )

        let revision = await clock.next()

        #expect(persisted.value == revision)
    }
}

private final class Persisted: @unchecked Sendable {  // SAFETY: written inside next(), read after it returns.
    var value: HybridTimestamp?
}
