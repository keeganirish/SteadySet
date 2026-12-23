import Domain
import Testing

struct ProfileValidationTests {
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
