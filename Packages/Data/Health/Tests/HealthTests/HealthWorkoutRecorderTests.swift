import Domain
import Foundation
import Testing

@testable import Health

struct HealthWorkoutRecorderTests {
    private static let start = Date(timeIntervalSince1970: 1_797_000_000)
    private static let hour: TimeInterval = 3_600
    private static let bodyMass = 80.0
    // 3.5 MET less the 1 MET spent at rest, for an 80 kg person over one hour.
    private static let kilocaloriesPerHour = 200.0
    private static let revisionMilliseconds = 1_797_000_100_000
    private static let revisionText = "001797000100000-000000000-00000000-0000-0000-0000-000000000001"

    private func workout(endedAt: Date?, deletedAt: Date? = nil) throws -> Workout {
        let revision = try #require(HybridTimestamp(encoded: Self.revisionText))
        return Workout(
            id: try #require(UUID(uuidString: "00000000-0000-0000-0000-000000000002")),
            startedAt: Self.start,
            endedAt: endedAt,
            deletedAt: deletedAt,
            revision: revision
        )
    }

    @Test("A finished workout is saved with its times and a sync identifier that replaces older copies")
    func savesFinishedWorkout() async throws {
        let client = RecordingClient()
        let finished = try workout(endedAt: Self.start.addingTimeInterval(Self.hour))

        await recorder(client, isEnabled: true).record(finished)

        let saved = try #require(await client.saved.first)
        #expect(saved.start == Self.start && saved.end == Self.start.addingTimeInterval(Self.hour))
        #expect(saved.syncIdentifier == finished.id.uuidString)
        #expect(saved.syncVersion == Self.revisionMilliseconds)
    }

    @Test("Calories are estimated from the latest body weight, and left out without one")
    func estimatesEnergy() async throws {
        let finished = try workout(endedAt: Self.start.addingTimeInterval(Self.hour))
        let weighed = RecordingClient(bodyMass: Self.bodyMass)
        let unweighed = RecordingClient()

        await recorder(weighed, isEnabled: true).record(finished)
        await recorder(unweighed, isEnabled: true).record(finished)

        #expect(try #require(await weighed.saved.first).kilocalories == Self.kilocaloriesPerHour)
        #expect(try #require(await unweighed.saved.first).kilocalories == nil)
    }

    @Test("A workout in progress, deleted, or without duration is skipped")
    func skipsUnfinishedWorkouts() async throws {
        let client = RecordingClient()
        let recorder = recorder(client, isEnabled: true)
        let end = Self.start.addingTimeInterval(Self.hour)

        await recorder.record(try workout(endedAt: nil))
        await recorder.record(try workout(endedAt: end, deletedAt: end))
        await recorder.record(try workout(endedAt: Self.start))

        #expect(await client.saved.isEmpty)
    }

    @Test("Nothing is saved while saving is off")
    func skipsWhenOff() async throws {
        let client = RecordingClient()
        let finished = try workout(endedAt: Self.start.addingTimeInterval(Self.hour))

        await recorder(client, isEnabled: false).record(finished)

        #expect(await client.saved.isEmpty)
    }

    @Test("Turning saving on follows the person's answer; a failed request or turning off leaves it off")
    func turnsOnWithPermission() async {
        let allowed = recorder(RecordingClient(allows: true), isEnabled: false)
        #expect(await allowed.setEnabled(true))
        #expect(await allowed.isEnabled())
        #expect(!(await allowed.setEnabled(false)))
        #expect(!(await allowed.isEnabled()))

        #expect(!(await recorder(RecordingClient(allows: false), isEnabled: false).setEnabled(true)))
        #expect(!(await recorder(RecordingClient(failsRequest: true), isEnabled: false).setEnabled(true)))
    }

    @Test("A failed save is reported, since the workout is already stored and Health holds a copy")
    func reportsFailedSave() async throws {
        let failures = Box(0)
        let recorder = HealthWorkoutRecorder(
            client: RecordingClient(fails: true),
            enabled: (load: { true }, store: { _ in }),
            reportFailure: { _ in failures.value += 1 }
        )

        await recorder.record(try workout(endedAt: Self.start.addingTimeInterval(Self.hour)))

        #expect(failures.value == 1)
    }

    @Test("Deleting a workout deletes its copy while saving is on, and reports a failed delete")
    func removesCopy() async throws {
        let finished = try workout(endedAt: Self.start.addingTimeInterval(Self.hour))
        let client = RecordingClient()
        await recorder(client, isEnabled: true).remove(finished)
        await recorder(client, isEnabled: false).remove(finished)
        #expect(await client.deleted == [finished.id.uuidString])

        let failures = Box(0)
        let failing = HealthWorkoutRecorder(
            client: RecordingClient(fails: true),
            enabled: (load: { true }, store: { _ in }),
            reportFailure: { _ in failures.value += 1 }
        )
        await failing.remove(finished)
        #expect(failures.value == 1)
    }

    private func recorder(_ client: RecordingClient, isEnabled: Bool) -> HealthWorkoutRecorder {
        let flag = Box(isEnabled)
        return HealthWorkoutRecorder(
            client: client,
            enabled: (load: { flag.value }, store: { flag.value = $0 }),
            reportFailure: { _ in }
        )
    }
}

private final class Box<Value>: @unchecked Sendable {  // SAFETY: each test uses it from one task at a time
    var value: Value

    init(_ value: Value) {
        self.value = value
    }
}

private actor RecordingClient: HealthStoreClient {
    struct Failure: Error {}

    private let allows: Bool
    private let failsRequest: Bool
    private let fails: Bool
    private let bodyMass: Double?
    private(set) var saved: [HealthWorkout] = []
    private(set) var deleted: [String] = []

    init(allows: Bool = true, failsRequest: Bool = false, fails: Bool = false, bodyMass: Double? = nil) {
        self.allows = allows
        self.failsRequest = failsRequest
        self.fails = fails
        self.bodyMass = bodyMass
    }

    func latestBodyMassKilograms() throws -> Double? {
        if fails { throw Failure() }
        return bodyMass
    }

    func requestWorkoutAccess() throws -> Bool {
        if failsRequest { throw Failure() }
        return allows
    }

    func save(_ workout: HealthWorkout) throws {
        if fails { throw Failure() }
        saved.append(workout)
    }

    func delete(syncIdentifier: String) throws {
        if fails { throw Failure() }
        deleted.append(syncIdentifier)
    }
}
