import Domain
import Foundation
import Testing

struct HybridLogicalClockTests {
    private let phone = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))
    private let tablet = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2))
    private let noon = Date(timeIntervalSince1970: 1_797_000_000)

    @Test("A wall clock stepping backwards never produces an earlier revision")
    func monotonicWhenWallClockStepsBack() {
        var clock = HybridLogicalClock(node: phone)

        let first = clock.tick(now: noon)
        let second = clock.tick(now: noon.addingTimeInterval(-60))

        #expect(second > first)
        #expect(second.milliseconds == first.milliseconds)
    }

    @Test("Changes within one millisecond are ordered by the counter")
    func counterOrdersSameMillisecond() {
        var clock = HybridLogicalClock(node: phone)

        let first = clock.tick(now: noon)
        let second = clock.tick(now: noon)

        #expect(second.counter == first.counter + 1)
    }

    @Test("An edit made after seeing a remote revision wins even when this device's clock is behind")
    func observingRemoteOrdersLaterLocalEdit() {
        let fiveMinutes: TimeInterval = 300
        var tabletClock = HybridLogicalClock(node: tablet)
        var phoneClock = HybridLogicalClock(node: phone)
        let tabletEdit = tabletClock.tick(now: noon)

        phoneClock.observe(tabletEdit, now: noon.addingTimeInterval(-fiveMinutes))
        let phoneEdit = phoneClock.tick(now: noon.addingTimeInterval(-fiveMinutes + 1))

        #expect(phoneEdit > tabletEdit)
    }

    @Test("Observing an older remote revision doesn't move the clock backwards")
    func observingOlderRemoteKeepsClock() {
        var phoneClock = HybridLogicalClock(node: phone)
        var tabletClock = HybridLogicalClock(node: tablet)
        let tabletEdit = tabletClock.tick(now: noon.addingTimeInterval(-60))
        let phoneEdit = phoneClock.tick(now: noon)

        phoneClock.observe(tabletEdit, now: noon)

        #expect(phoneClock.latest > phoneEdit)
        #expect(phoneClock.latest.milliseconds == phoneEdit.milliseconds)
    }

    @Test("Observing a revision from the same millisecond advances past its counter")
    func observingSameMillisecondAdvancesCounter() {
        var phoneClock = HybridLogicalClock(node: phone)
        var tabletClock = HybridLogicalClock(node: tablet)
        _ = tabletClock.tick(now: noon)
        let tabletEdit = tabletClock.tick(now: noon)

        phoneClock.observe(tabletEdit, now: noon)

        #expect(phoneClock.tick(now: noon) > tabletEdit)
    }

    @Test("A resumed clock never reissues a persisted revision")
    func resumedClockContinuesAfterPersisted() {
        var original = HybridLogicalClock(node: phone)
        let persisted = original.tick(now: noon)

        var resumed = HybridLogicalClock(resuming: persisted)

        #expect(resumed.tick(now: noon.addingTimeInterval(-3_600)) > persisted)
    }

    @Test("A clock set before 1970 still issues valid, encodable revisions")
    func clampsPre1970Clock() throws {
        var clock = HybridLogicalClock(node: phone)

        let revision = clock.tick(now: Date(timeIntervalSince1970: -1))

        #expect(revision.milliseconds == 0)
        #expect(try #require(HybridTimestamp(encoded: revision.encoded)) == revision)
    }

    @Test("A full counter spills into the next millisecond instead of overflowing the encoding")
    func counterOverflowSpills() throws {
        let saturated = try #require(HybridTimestamp(encoded: "001797000000000-999999999-\(phone.uuidString)"))
        var clock = HybridLogicalClock(resuming: saturated)

        let next = clock.tick(now: noon)

        #expect(next > saturated)
        #expect(next.milliseconds == saturated.milliseconds + 1)
        #expect(next.counter == 0)
    }
}
