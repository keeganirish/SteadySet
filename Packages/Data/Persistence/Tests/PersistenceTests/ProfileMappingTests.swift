import Domain
import Foundation
import Testing

@testable import Persistence

struct ProfileMappingTests {
    private let measuredAt = Date(timeIntervalSince1970: 1_797_000_000)

    private func revision() throws -> HybridTimestamp {
        try #require(HybridTimestamp(encoded: StoreFixture.revision))
    }

    @Test(
        "Body weight and circumferences survive a round trip",
        arguments: [BodyMeasurement.bodyWeight(Weight.maximum), .circumference(.waist, millimetres: 812)]
    )
    func bodyMetricRoundTrips(measurement: BodyMeasurement) throws {
        let metric = BodyMetric(
            id: StoreFixture.id(20),
            measurement: measurement,
            measuredAt: measuredAt,
            revision: try revision()
        )

        #expect(try BodyMetricEntity(metric).domainValue() == metric)
    }

    @Test("A gym's equipment survives a round trip and is stored in a stable order")
    func gymRoundTrips() throws {
        let gym = GymProfile(
            id: StoreFixture.id(30),
            name: "Home",
            equipment: [.dumbbell, .bench, .pullUpBar],
            revision: try revision()
        )

        let entity = GymProfileEntity(gym)

        #expect(entity.equipment == ["bench", "dumbbell", "pullUpBar"])
        #expect(try entity.domainValue() == gym)
    }

    @Test("A profile survives a round trip")
    func profileRoundTrips() throws {
        let profile = UserProfile(
            id: StoreFixture.id(40),
            weightUnit: .pounds,
            activeGymProfileID: StoreFixture.id(30),
            revision: try revision()
        )

        #expect(try UserProfileEntity(profile).domainValue() == profile)
    }

    @Test("Onboarding answers survive a round trip")
    func trainingRoundTrips() throws {
        let training = TrainingProfile(
            goal: .strength,
            experience: .experienced,
            weekdays: [.monday, .wednesday, .friday],
            tier: .dumbbells,
            hasPullUpBar: true
        )
        let profile = UserProfile(
            id: StoreFixture.id(40),
            weightUnit: .kilograms,
            defaultRest: .seconds(150),
            training: training,
            hasFinishedOnboarding: true,
            revision: try revision()
        )

        #expect(try UserProfileEntity(profile).domainValue() == profile)
    }

    @Test("A stored goal without its other answers is corruption")
    func partialTrainingIsCorrupt() throws {
        let profile = UserProfile(id: StoreFixture.id(40), weightUnit: .pounds, revision: try revision())
        let entity = UserProfileEntity(profile)
        entity.trainingGoal = TrainingGoal.muscle.rawValue

        #expect(throws: PersistenceError.corruptRecord(id: profile.id)) { try entity.domainValue() }
    }
}
