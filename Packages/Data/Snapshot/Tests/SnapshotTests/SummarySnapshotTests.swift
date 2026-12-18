import Domain
import Foundation
import Testing

@testable import Snapshot

struct SummarySnapshotTests {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    private static let nowSeconds: TimeInterval = 1_797_422_400
    private static let monday = 2
    private static let revision = "000000000000001-000000000-00000000-0000-0000-0000-000000000001"
    private static let routineID = UUID(uuid: (1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
    private static let workoutID = UUID(uuid: (2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
    private let now = Date(timeIntervalSince1970: nowSeconds)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.firstWeekday = Self.monday
        return calendar
    }

    private func snapshot(days: Int) throws -> SummarySnapshot {
        let revision = try #require(HybridTimestamp(encoded: Self.revision))
        let routine = Routine(
            id: Self.routineID,
            name: "Full Body",
            exercises: [],
            weekdays: [.monday, .wednesday, .friday],
            revision: revision
        )
        let ended = try #require(calendar.date(byAdding: .day, value: -2, to: now))
        let workout = Workout(
            id: Self.workoutID,
            routineID: Self.routineID,
            startedAt: ended,
            endedAt: ended,
            revision: revision
        )
        return SummarySnapshot(
            routines: [routine],
            workouts: [workout],
            activeRoutineID: nil,
            now: now,
            calendar: calendar,
            days: days
        )
    }

    @Test("Entries start now and then follow each midnight, judged as of that day")
    func entriesPerDay() throws {
        let snapshot = try snapshot(days: 3)
        let today = calendar.startOfDay(for: now)
        let thursday = try #require(calendar.date(byAdding: .day, value: 1, to: today))
        let friday = try #require(calendar.date(byAdding: .day, value: 2, to: today))

        #expect(snapshot.entries.map(\.date) == [now, thursday, friday])
        #expect(snapshot.entries[0].next?.name == "Full Body")
        #expect(snapshot.entries[0].streak == 2)
        #expect(snapshot.entries[0].week.map(\.status) == [.trained, .rest, .due, .rest, .planned, .rest, .rest])
        // Wednesday went unworked, so Thursday starts over: its rest day is the only one.
        #expect(snapshot.entries[1].streak == 1)
        #expect(snapshot.entries[1].done == 1)
        #expect(snapshot.entries[1].planned == 3)
    }

    @Test("The entry for a moment is the latest one that has started")
    func entryAtDate() throws {
        let snapshot = try snapshot(days: 3)

        #expect(snapshot.entry(at: now.addingTimeInterval(1)) == snapshot.entries[0])
        #expect(snapshot.entry(at: snapshot.entries[2].date) == snapshot.entries[2])
        #expect(snapshot.entry(at: .distantPast) == snapshot.entries[0])
    }

    @Test("A snapshot survives a round trip through its file")
    func fileRoundTrip() throws {
        let directory = try FileManager.default.url(
            for: .itemReplacementDirectory,
            in: .userDomainMask,
            appropriateFor: FileManager.default.temporaryDirectory,
            create: true
        )
        let file = SnapshotFile(directory: directory)
        let snapshot = try snapshot(days: 2)

        #expect(try file.read() == nil)
        try file.write(snapshot)
        #expect(try file.read() == snapshot)
    }
}
