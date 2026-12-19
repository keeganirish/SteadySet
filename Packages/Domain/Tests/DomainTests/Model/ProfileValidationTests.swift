import Domain
import Foundation
import Testing

struct ProfileValidationTests {
    private let measuredAt = Date(timeIntervalSince1970: 1_797_000_000)

    @Test("Circumferences must be positive and humanly possible", arguments: [0, 3_001])
    func rejectsImpossibleCircumference(millimetres: Int) throws {
        let metric = BodyMetric(
            id: Fixture.id(1),
            measurement: .circumference(.waist, millimetres: millimetres),
            measuredAt: measuredAt,
            revision: try Fixture.timestamp()
        )

        #expect(throws: ValidationError(field: .circumference)) { try metric.validate() }
    }

    @Test("Body weight needs no extra check because Weight is always in range")
    func acceptsBodyWeight() throws {
        let metric = BodyMetric(
            id: Fixture.id(1),
            measurement: .bodyWeight(try #require(Weight(180, .pounds))),
            measuredAt: measuredAt,
            revision: try Fixture.timestamp()
        )

        #expect(throws: Never.self) { try metric.validate() }
    }

    @Test("A gym profile needs a name")
    func rejectsUnnamedGym() throws {
        let gym = GymProfile(id: Fixture.id(1), name: " ", equipment: [.dumbbell], revision: try Fixture.timestamp())

        #expect(throws: ValidationError(field: .name)) { try gym.validate() }
    }

    @Test("Onboarding answers need at least one training day; skipping onboarding is valid")
    func requiresTrainingDays() throws {
        let training = TrainingProfile(
            goal: .general,
            experience: .new,
            weekdays: [],
            tier: .bodyweight,
            hasPullUpBar: false
        )
        let answered = UserProfile(
            id: Fixture.id(1),
            weightUnit: .pounds,
            training: training,
            revision: try Fixture.timestamp()
        )
        let skipped = UserProfile(
            id: Fixture.id(1),
            weightUnit: .pounds,
            hasFinishedOnboarding: true,
            revision: try Fixture.timestamp()
        )

        #expect(throws: ValidationError(field: .trainingDays)) { try answered.validate() }
        #expect(throws: Never.self) { try skipped.validate() }
    }

    @Test("The default rest must be within the rest limits, and falls back to the app's when unset")
    func defaultRest() throws {
        var profile = UserProfile(id: Fixture.id(1), weightUnit: .pounds, revision: try Fixture.timestamp())
        #expect(profile.preferences == .standard)

        profile.defaultRest = .seconds(120)
        #expect(profile.preferences.rest == .seconds(120))
        #expect(throws: Never.self) { try profile.validate() }
        profile.defaultRest = .seconds(3_601)
        #expect(throws: ValidationError(field: .rest)) { try profile.validate() }
    }
}
