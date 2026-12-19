import Foundation

/// The best personal record from one workout, for the Recent PR widget.
public struct RecentRecord: Equatable, Sendable {
    // The order lifters rank records in: a heavier weight means more than a higher estimate,
    // which means more than extra reps or volume.
    private static let rank: [PersonalRecord] = [.heaviestWeight, .estimatedOneRepMax, .mostRepsAtWeight, .setVolume]

    /// The set that made the record.
    public let set: WorkoutSet
    /// The kind of record, the highest-ranked when the set made several.
    public let record: PersonalRecord

    /// The best record among `sets`, one workout's sets, each judged against the sets in
    /// `history` completed before it; `nil` if none made a record. Ties go to the heavier set.
    public init?(in sets: [WorkoutSet], history: [WorkoutSet]) {
        let found = sets.flatMap { set -> [(set: WorkoutSet, record: PersonalRecord)] in
            guard let done = set.completedAt else { return [] }
            let earlier = history.filter { ($0.completedAt ?? .distantFuture) < done }
            return PersonalRecord.achieved(by: set, comparedWith: earlier).map { (set, $0) }
        }
        let best = found.min { lhs, rhs in
            let (left, right) = (Self.position(of: lhs.record), Self.position(of: rhs.record))
            return left == right ? lhs.set.weight > rhs.set.weight : left < right
        }
        guard let best else { return nil }
        (set, record) = best
    }

    private static func position(of record: PersonalRecord) -> Int {
        rank.firstIndex(of: record) ?? rank.count
    }
}
