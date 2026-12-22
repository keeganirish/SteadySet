import Domain
import Foundation
import Testing

@testable import OnboardingViewModels

@MainActor
struct OnboardingModelTests {
    @Test("Answering every question shows the plan for those answers")
    func answersLeadToPlan() {
        let fixture = OnboardingFixture()

        fixture.answer(.strength, .experienced, days: [.monday, .tuesday, .thursday, .friday])

        #expect(fixture.model.step == .plan)
        #expect(fixture.model.plan.map(\.day) == [.upperA, .lowerA, .upperB, .lowerB])
        #expect(fixture.model.otherGoals == [.muscle, .athletic, .general])
    }

    @Test("Training days need at least one day before moving on")
    func daysRequired() {
        let fixture = OnboardingFixture()
        fixture.model.advance()
        fixture.model.choose(TrainingGoal.general)
        fixture.model.choose(TrainingExperience.new)

        fixture.model.weekdays = []
        fixture.model.advance()

        #expect(fixture.model.step == .days)
    }

    @Test("New lifters choosing five or more days see the note about fewer days")
    func fewerDaysNote() {
        let fixture = OnboardingFixture()
        fixture.model.advance()
        fixture.model.choose(TrainingGoal.general)
        fixture.model.choose(TrainingExperience.new)

        fixture.model.weekdays = [.monday, .tuesday, .wednesday, .thursday]
        #expect(!fixture.model.suggestsFewerDays)
        fixture.model.weekdays.insert(.friday)
        #expect(fixture.model.suggestsFewerDays)
        fixture.model.back()
        fixture.model.choose(TrainingExperience.experienced)
        #expect(!fixture.model.suggestsFewerDays)
    }

    @Test("Starting the plan saves its routines and the answers, then finishes")
    func startPlanSaves() async throws {
        let fixture = OnboardingFixture()
        fixture.answer()

        await fixture.model.startPlan(replacing: false)

        let routines = await fixture.stores.routines()
        let profile = try #require(await fixture.stores.profile())
        #expect(routines.map(\.name).sorted() == ["fullBodyA", "fullBodyB", "fullBodyC"])
        #expect(Set(routines.flatMap(\.weekdays)) == OnboardingModel.suggestedDays)
        #expect(profile.training?.goal == .muscle)
        #expect(profile.weightUnit == .kilograms)
        #expect(profile.hasFinishedOnboarding)
        #expect(fixture.model.isFinished)
    }

    @Test("Another goal's plan is saved with that goal")
    func otherPlan() async throws {
        let fixture = OnboardingFixture()
        fixture.answer(.muscle)

        fixture.model.showPlan(for: .athletic)
        await fixture.model.startPlan(replacing: false)

        let profile = try #require(await fixture.stores.profile())
        #expect(profile.training?.goal == .athletic)
    }

    @Test("A failed save keeps setup open, and a retry saves the same routines once")
    func failedSaveRetries() async throws {
        let fixture = OnboardingFixture()
        fixture.answer()
        await fixture.stores.setFailsWrites(true)

        await fixture.model.startPlan(replacing: false)
        #expect(fixture.model.failure == .saveFailed)
        #expect(!fixture.model.isFinished)

        await fixture.stores.setFailsWrites(false)
        await fixture.model.startPlan(replacing: false)
        #expect(await fixture.stores.routines().count == fixture.model.plan.count)
        #expect(fixture.model.isFinished)
    }

    @Test("Skipping saves no answers and no routines but doesn't ask again")
    func skipFinishes() async throws {
        let fixture = OnboardingFixture()

        await fixture.model.skip()

        let profile = try #require(await fixture.stores.profile())
        #expect(profile.training == nil)
        #expect(profile.hasFinishedOnboarding)
        #expect(await fixture.stores.routines().isEmpty)
    }

    @Test("Building your own keeps the answers without saving routines")
    func buildOwnKeepsAnswers() async throws {
        let fixture = OnboardingFixture()
        fixture.answer(.general, .experienced, tier: .bodyweight)

        await fixture.model.buildOwn()

        let profile = try #require(await fixture.stores.profile())
        #expect(profile.training?.tier == .bodyweight)
        #expect(await fixture.stores.routines().isEmpty)
    }

    @Test("Revisiting from Settings shows the saved answers' plan, and adding it keeps existing routines")
    func revisitFindsPlan() async throws {
        let fixture = OnboardingFixture()
        fixture.answer()
        await fixture.model.startPlan(replacing: false)
        let saved = try #require(await fixture.stores.profile()?.training)

        fixture.model.revisit(saved, unit: .kilograms, at: .plan)
        #expect(fixture.model.step == .plan)
        #expect(!fixture.model.isFinished)
        fixture.model.showPlan(for: .strength)
        await fixture.model.startPlan(replacing: false)

        #expect(await fixture.stores.routines().count == 6)
        #expect(await fixture.stores.profile()?.training?.goal == .strength)
    }

    @Test("With routines already scheduled, starting a plan asks; replacing clears their days but keeps them")
    func replacesSchedule() async throws {
        let fixture = OnboardingFixture()
        fixture.answer()
        await fixture.model.requestStart()
        #expect(!fixture.model.asksToReplace)
        let old = Set(await fixture.stores.routines().map(\.id))
        let saved = try #require(await fixture.stores.profile()?.training)

        fixture.model.revisit(saved, unit: .kilograms, at: .plan)
        await fixture.model.requestStart()
        #expect(fixture.model.asksToReplace)
        #expect(await fixture.stores.routines().count == old.count)
        await fixture.model.startPlan(replacing: true)

        let routines = await fixture.stores.routines()
        #expect(routines.count == old.count * 2)
        #expect(routines.allSatisfy { $0.weekdays.isEmpty == old.contains($0.id) })
    }

    @Test("Changing answers starts at the first question and never goes back to the welcome screen")
    func revisitChangesAnswers() {
        let fixture = OnboardingFixture()

        fixture.model.revisit(nil, unit: .pounds, at: .plan)
        fixture.model.back()

        #expect(fixture.model.step == .goal)
        #expect(fixture.model.isRevisiting)
        #expect(fixture.model.weekdays == OnboardingModel.suggestedDays)
    }
}
