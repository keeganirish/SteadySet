import Domain
import Foundation
import Testing

struct ProfileValidationTests {
    private let measuredAt = Date(timeIntervalSince1970: 1_797_000_000)

    @Test("A weekly target must fit in a week", arguments: [0, 8])
    func rejectsImpossibleWeeklyTarget(target: Int) throws {
        let profile = UserProfile(
            id: Fixture.id(1),
            weightUnit: .pounds,
            weeklyTarget: target,
            revision: try Fixture.timestamp()
        )

        #expect(throws: ValidationError(field: .weeklyTarget)) { try profile.validate() }
    }

    @Test("Every target from one to seven is valid", arguments: 1...7)
    func acceptsWeeklyTargets(target: Int) throws {
        let profile = UserProfile(
            id: Fixture.id(1),
            weightUnit: .pounds,
            weeklyTarget: target,
            revision: try Fixture.timestamp()
        )

        #expect(throws: Never.self) { try profile.validate() }
    }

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
}
