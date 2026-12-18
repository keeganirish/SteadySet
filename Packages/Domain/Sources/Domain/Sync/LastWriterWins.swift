/// A record whose concurrent versions are reconciled by last-writer-wins.
///
/// The whole record is one register: a soft delete is just a newer revision with `deletedAt`
/// set, so "delete on one phone, edit on another" resolves like any other pair of edits.
public protocol Revisioned {
    /// When this version was written, on the writer's hybrid logical clock.
    var revision: HybridTimestamp { get }
}

extension Revisioned {
    /// The version that wins: the later revision, whichever side it came from.
    ///
    /// Commutative and idempotent, so devices that merge in different orders, or retry a
    /// merge, converge on the same record.
    public func merged(with other: Self) -> Self {
        other.revision > revision ? other : self
    }
}
