import Domain
import Foundation
import Testing

@testable import Snapshot

struct ProgressSnapshotTests {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    private static let now = Date(timeIntervalSince1970: 1_797_422_400)
    private static let earlierSeconds: TimeInterval = -3_600
    private static let revision = "000000000000001-000000000-00000000-0000-0000-0000-000000000001"
    private static let id = UUID(uuid: (1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
    private static let earlierID = UUID(uuid: (2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))

    private func record() throws -> RecentRecord {
        let set = WorkoutSet(
            id: Self.id,
            workoutID: Self.id,
            exerciseID: Self.id,
            position: 0,
            reps: 3,
            weight: try #require(Weight(225, .pounds)),
            completedAt: Self.now,
            revision: try #require(HybridTimestamp(encoded: Self.revision))
        )
        let earlier = WorkoutSet(
            id: Self.earlierID,
            workoutID: Self.id,
            exerciseID: Self.id,
            position: 0,
            reps: 3,
            weight: try #require(Weight(200, .pounds)),
            completedAt: Self.now.addingTimeInterval(Self.earlierSeconds),
            revision: try #require(HybridTimestamp(encoded: Self.revision))
        )
        return try #require(RecentRecord(in: [set], history: [earlier]))
    }

    @Test("The record and volume are converted to the person's unit")
    func converts() throws {
        let weeks = [WeekVolume(start: Self.now, grams: 4_535_924)]

        let progress = ProgressSnapshot(record: try record(), exerciseName: "Bench Press", weeks: weeks, unit: .pounds)

        #expect(progress.unit == .pounds)
        #expect(progress.record?.exercise == "Bench Press")
        #expect(progress.record?.kind == .heaviestWeight)
        #expect(abs((progress.record?.weight ?? 0) - 225) < 0.001)
        #expect(abs((progress.weeks.first?.volume ?? 0) - 10_000) < 0.01)
    }

    @Test("Widgets show the weeks up to the one they're drawn for")
    func weeksEndingAtDate() {
        let calendar = Calendar(identifier: .gregorian)
        let starts = (0..<3).compactMap { calendar.date(byAdding: .weekOfYear, value: $0, to: Self.now) }
        let progress = ProgressSnapshot(
            record: nil,
            exerciseName: "",
            weeks: starts.map { WeekVolume(start: $0, grams: 0) },
            unit: .kilograms
        )

        #expect(progress.weeks(endingAt: starts[1], count: 1).map(\.start) == [starts[1]])
        #expect(progress.weeks(endingAt: starts[2], count: 5).count == 3)
    }
}
