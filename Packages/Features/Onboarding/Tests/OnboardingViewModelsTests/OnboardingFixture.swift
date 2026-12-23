import Domain
import DomainTestDoubles
import Foundation

@testable import OnboardingViewModels

/// A store, clock and ID sequence shared by one test.
@MainActor
struct OnboardingFixture {
    // Wednesday 16 Dec 2026, 12:00 UTC.
    nonisolated private static let nowSeconds: TimeInterval = 1_797_422_400
    nonisolated private static let now = Date(timeIntervalSince1970: nowSeconds)

    let stores = InMemoryStores()
    let ids = SequentialIDs()
    let model: OnboardingModel

    init() {
        let ids = ids
        let revisions = RevisionClock(resuming: nil, node: ids.make(), now: { Self.now }, persist: { _ in })
        model = OnboardingModel(
            dependencies: OnboardingDependencies(
                profiles: stores,
                exercises: stores,
                routines: stores,
                revisions: revisions,
                makeID: { ids.make() },
                dayName: { $0.rawValue }
            )
        )
    }

    /// Answers every question and lands on the plan screen.
    func answer(
        _ goal: TrainingGoal = .muscle,
        _ experience: TrainingExperience = .new,
        days: Set<Weekday> = OnboardingModel.suggestedDays,
        tier: EquipmentTier = .fullGym,
        unit: WeightUnit = .kilograms
    ) {
        model.advance()
        model.choose(goal)
        model.choose(experience)
        model.weekdays = days
        model.advance()
        model.choose(tier)
        model.advance()
        model.choose(unit)
    }
}
