import Foundation

/// Issues revision timestamps that never go backwards and always sort after any remote
/// revision this install has seen, even when device clocks disagree.
///
/// Follows Kulkarni et al., "Logical Physical Clocks" (2014). Wall time is passed in rather
/// than read here so callers inject their clock and tests stay deterministic.
public struct HybridLogicalClock: Sendable {
    private static let millisecondsPerSecond = 1_000.0

    /// The most recent timestamp issued or observed.
    public private(set) var latest: HybridTimestamp

    /// Starts a new install's clock.
    public init(node: UUID) {
        latest = HybridTimestamp(milliseconds: 0, counter: 0, node: node)
    }

    /// Restarts from the last persisted timestamp, so a relaunch can't reissue an old one.
    public init(resuming latest: HybridTimestamp) {
        self.latest = latest
    }

    /// Timestamps a local change.
    public mutating func tick(now: Date) -> HybridTimestamp {
        advance(to: max(latest.milliseconds, Self.milliseconds(of: now)), alsoAfter: nil)
    }

    /// Moves the clock past a revision received from another device, so the next local
    /// change sorts after it.
    public mutating func observe(_ remote: HybridTimestamp, now: Date) {
        let wall = max(latest.milliseconds, remote.milliseconds, Self.milliseconds(of: now))
        advance(to: wall, alsoAfter: remote.milliseconds == wall ? remote.counter : nil)
    }

    @discardableResult
    private mutating func advance(to wall: Int64, alsoAfter remoteCounter: Int?) -> HybridTimestamp {
        var counter = -1
        if wall == latest.milliseconds { counter = latest.counter }
        if let remoteCounter { counter = max(counter, remoteCounter) }
        counter += 1

        var milliseconds = wall
        // Spilling into the next millisecond keeps order and the fixed-width encoding intact.
        if counter > HybridTimestamp.maximumCounter {
            milliseconds += 1
            counter = 0
        }
        latest = HybridTimestamp(milliseconds: milliseconds, counter: counter, node: latest.node)
        return latest
    }

    private static func milliseconds(of date: Date) -> Int64 {
        let milliseconds = (date.timeIntervalSince1970 * Self.millisecondsPerSecond).rounded(.down)
        // A clock set before 1970 or absurdly far ahead is clamped so encoding stays valid;
        // ordering still comes from `latest`, so nothing is lost.
        return Int64(min(max(milliseconds, 0), Double(HybridTimestamp.maximumMilliseconds)))
    }
}
