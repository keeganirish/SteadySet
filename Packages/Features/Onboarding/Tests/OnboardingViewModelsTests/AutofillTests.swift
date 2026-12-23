import Domain
import Foundation
import Testing

@testable import OnboardingViewModels

@MainActor
struct AutofillTests {
    private let fixture = OnboardingFixture()
    private var model: OnboardingModel { fixture.model }

    /// Saves the preset plan for `days`, then opens Find a Plan again with those routines loaded.
    private func revisit(days: Set<Weekday> = [.monday, .wednesday, .friday]) async throws {
        fixture.answer(days: days)
        await model.startPlan()
        let saved = try #require(await fixture.stores.profile()?.training)
        model.revisit(saved, unit: .pounds, at: .plan)
        await model.loadRoutines()
    }

    private func week() async throws -> [Weekday: String] {
        let plan = try await WeekPlan.load(from: fixture.stores)
        return plan.routines.reduce(into: [:]) { week, routine in
            for weekday in plan.weekdays(of: routine.id) { week[weekday] = routine.name }
        }
    }

    @Test("First launch doesn't offer saved routines")
    func firstLaunchHasNoRoutines() async {
        fixture.answer()

        await model.loadRoutines()

        #expect(!model.canUseRoutines)
    }

    @Test("Saved routines fill the week, and starting it adds no routines")
    func fillsFromSavedRoutines() async throws {
        try await revisit()
        let before = await fixture.stores.routines().count

        model.useRoutines(true)
        await model.startPlan()

        #expect(await fixture.stores.routines().count == before)
        #expect(try await week() == [.monday: "fullBodyA", .wednesday: "fullBodyB", .friday: "fullBodyC"])
    }

    @Test("The days come from My Week until the person answers that question again")
    func myWeekDaysWin() async throws {
        try await revisit()
        var training = try #require(await fixture.stores.profile()?.training)
        training.weekdays = [.sunday]

        model.revisit(training, unit: .pounds, at: .plan)
        model.useRoutines(true)
        #expect(model.autofill?.days.map(\.weekday) == [.monday, .wednesday, .friday])

        model.revisit(training, unit: .pounds, at: .goal)
        model.choose(TrainingGoal.muscle)
        model.choose(TrainingExperience.new)
        model.advance()
        model.advance()
        model.choose(WeightUnit.pounds)
        model.useRoutines(true)
        #expect(model.autofill?.days.map(\.weekday) == [.sunday])
    }

    @Test("A changed day is saved as chosen, and a day set to rest has no workout")
    func savesChangedDays() async throws {
        try await revisit()
        model.useRoutines(true)
        let other = try #require(model.autofill?.routines.first { $0.name == "fullBodyC" })

        model.choose(.picked(other), on: .monday)
        model.choose(.rest, on: .wednesday)
        await model.startPlan()

        #expect(try await week() == [.monday: "fullBodyC", .friday: "fullBodyC"])
    }

    @Test("Two open days of the same kind share one suggested routine")
    func suggestedWorkoutsAreShared() {
        let everyDay = TrainingProfile(
            goal: .muscle,
            experience: .new,
            weekdays: Set(Weekday.allCases),
            tier: .fullGym,
            hasPullUpBar: false
        )
        var draft = AutofillDraft(routines: [], for: everyDay, catalog: ExerciseCatalog([]))
        #expect(draft.plan.week.isEmpty)

        for weekday in Weekday.allCases {
            draft.suggest(on: weekday, makeID: fixture.ids.make)
        }

        // Seven days repeat the six-day split's first day.
        #expect(draft.plan.added.count == 6)
        #expect(draft.plan.week.count == 7)
    }

    @Test("A suggested workout is saved with the week")
    func savesSuggestedWorkout() async throws {
        try await revisit()
        let before = await fixture.stores.routines().count
        model.useRoutines(true)

        model.suggestWorkout(on: .monday)
        await model.startPlan()

        #expect(await fixture.stores.routines().count == before + 1)
    }

    @Test("Turning the switch off goes back to the preset plan")
    func switchesBack() async throws {
        try await revisit()

        model.useRoutines(true)
        model.useRoutines(false)

        #expect(model.autofill == nil)
        #expect(!model.plan.isEmpty)
    }

    @Test("A week of rest days can't be started")
    func emptyWeekCannotStart() async throws {
        try await revisit(days: [.monday])
        model.useRoutines(true)
        #expect(model.canStart)

        model.choose(.rest, on: .monday)

        #expect(!model.canStart)
    }

    @Test("Opened from My Week, saved routines are on, and starting doesn't ask first")
    func opensUsingRoutines() async throws {
        try await revisit()
        let training = try #require(await fixture.stores.profile()?.training)
        let before = ReplacedWeek(days: await fixture.stores.plannedDays(), added: [])

        model.revisit(training, unit: .pounds, at: .plan, usingRoutines: true)
        await model.loadRoutines()
        #expect(model.autofill != nil)
        await model.requestStart()

        #expect(!model.asksToReplace)
        #expect(model.isFinished)
        #expect(model.replacedWeek == before)
    }
}
