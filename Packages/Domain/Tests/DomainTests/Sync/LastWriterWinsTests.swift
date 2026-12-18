import Domain
import Foundation
import Testing

struct LastWriterWinsTests {
    private struct LoggedSet: Revisioned, Equatable {
        var reps: Int
        var deletedAt: Date?
        var revision: HybridTimestamp
    }

    private let phone = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))
    private let tablet = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2))
    private let noon = Date(timeIntervalSince1970: 1_797_000_000)

    @Test("The later revision wins whichever side it arrives on")
    func laterRevisionWinsBothWays() {
        var phoneClock = HybridLogicalClock(node: phone)
        var tabletClock = HybridLogicalClock(node: tablet)
        let older = LoggedSet(reps: 8, revision: phoneClock.tick(now: noon))
        let newer = LoggedSet(reps: 10, revision: tabletClock.tick(now: noon.addingTimeInterval(1)))

        #expect(older.merged(with: newer) == newer)
        #expect(newer.merged(with: older) == newer)
    }

    @Test("A delete made after an edit removes the set on every device")
    func laterDeleteWins() {
        var phoneClock = HybridLogicalClock(node: phone)
        var tabletClock = HybridLogicalClock(node: tablet)
        let edit = LoggedSet(reps: 10, revision: tabletClock.tick(now: noon))
        let delete = LoggedSet(reps: 8, deletedAt: noon, revision: phoneClock.tick(now: noon.addingTimeInterval(1)))

        #expect(edit.merged(with: delete).deletedAt != nil)
    }

    @Test("An edit made after a delete restores the set rather than losing the edit")
    func laterEditRestores() {
        var phoneClock = HybridLogicalClock(node: phone)
        var tabletClock = HybridLogicalClock(node: tablet)
        let delete = LoggedSet(reps: 8, deletedAt: noon, revision: phoneClock.tick(now: noon))
        let edit = LoggedSet(reps: 10, revision: tabletClock.tick(now: noon.addingTimeInterval(1)))

        let merged = delete.merged(with: edit)

        #expect(merged.deletedAt == nil)
        #expect(merged.reps == 10)
    }

    @Test("Edits in the same millisecond on two devices resolve identically on both")
    func simultaneousEditsConverge() {
        var phoneClock = HybridLogicalClock(node: phone)
        var tabletClock = HybridLogicalClock(node: tablet)
        let phoneEdit = LoggedSet(reps: 8, revision: phoneClock.tick(now: noon))
        let tabletEdit = LoggedSet(reps: 10, revision: tabletClock.tick(now: noon))

        #expect(phoneEdit.merged(with: tabletEdit) == tabletEdit.merged(with: phoneEdit))
    }

    @Test("Merging a record with itself, as a retried sync does, changes nothing")
    func mergeIsIdempotent() {
        var clock = HybridLogicalClock(node: phone)
        let set = LoggedSet(reps: 8, revision: clock.tick(now: noon))

        #expect(set.merged(with: set) == set)
    }
}
