import Foundation

/// The install's one source of revisions, shared by every screen that writes.
///
/// Repositories drop a write whose revision isn't newer than the stored one, so a clock that
/// went backwards would lose edits silently. Persisting each issued timestamp and resuming
/// from it on launch keeps revisions increasing even if the device clock is set back.
public actor RevisionClock {
    private var clock: HybridLogicalClock
    private let now: @Sendable () -> Date
    private let persist: @Sendable (HybridTimestamp) -> Void

    /// Resumes from `latest` when there is one, otherwise starts a new clock for `node`.
    public init(
        resuming latest: HybridTimestamp?,
        node: UUID,
        now: @escaping @Sendable () -> Date,
        persist: @escaping @Sendable (HybridTimestamp) -> Void
    ) {
        clock = latest.map(HybridLogicalClock.init(resuming:)) ?? HybridLogicalClock(node: node)
        self.now = now
        self.persist = persist
    }

    /// A revision later than every one issued before.
    public func next() -> HybridTimestamp {
        let revision = clock.tick(now: now())
        persist(revision)
        return revision
    }

    /// Moves past `revision`, read from a backup, so the next edit sorts after it.
    public func observe(_ revision: HybridTimestamp) {
        clock.observe(revision, now: now())
        persist(clock.latest)
    }
}
