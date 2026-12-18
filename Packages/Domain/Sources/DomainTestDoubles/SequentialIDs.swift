import Foundation

/// Hands out predictable UUIDs (…0001, …0002, …) so tests can name the records they expect.
public final class SequentialIDs: @unchecked Sendable {  // SAFETY: `next` is only touched under `lock`.
    private let lock = NSLock()
    private var next: UInt8 = 0

    /// Starts at …0001.
    public init() {}

    /// The next ID in the sequence.
    public func make() -> UUID {
        lock.withLock {
            next += 1
            return UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, next))
        }
    }
}
