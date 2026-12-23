import Domain
import Foundation
import Observation

/// First-launch setup: goal, experience, training days, equipment and units, then a
/// recommended weekly plan to start, swap for another goal's plan, or skip for an empty start.
@MainActor
@Observable
public final class OnboardingModel {
    /// The screens in order.
    public enum Step: Int, CaseIterable, Sendable {
        case welcome, goal, experience, days, equipment, units, plan
    }

    /// Monday, Wednesday and Friday: three full-body days with a rest day between each.
    public static let suggestedDays: Set<Weekday> = [.monday, .wednesday, .friday]
    private static let fewerDaysThreshold = 5

    /// The screen showing.
    public private(set) var step = Step.welcome
    /// The goal answer.
    public private(set) var goal: TrainingGoal?
    /// The experience answer.
    public private(set) var experience: TrainingExperience?
    /// The equipment answer.
    public private(set) var tier: EquipmentTier?
    /// The unit answer; pounds until the person picks.
    public private(set) var unit = WeightUnit.pounds
    /// Training days; the number picks the split.
    public var weekdays = OnboardingModel.suggestedDays
    /// Allows pull-ups outside a full gym.
    public var hasPullUpBar = false
    /// The goal whose plan is shown: the answer, until the person looks at another.
    public private(set) var planGoal: TrainingGoal?
    /// The plan shown on the last screen.
    public private(set) var plan: [PlannedRoutine] = []
    /// The week filled from saved routines, while the person uses them instead of the plan.
    public private(set) var autofill: AutofillDraft?
    /// The week a filled one replaced, so the app can offer to undo it.
    public private(set) var replacedWeek: ReplacedWeek?
    /// Set once the answers are saved, so the app can move on.
    public private(set) var isFinished = false
    /// Whether this is a return visit from Settings rather than first launch.
    public private(set) var isRevisiting = false
    /// Whether to ask what happens to the schedule the person already has before starting the plan.
    public var asksToReplace = false
    /// The last error, until the screen shows it and clears it.
    public var failure: OnboardingFailure?

    private let dependencies: OnboardingDependencies
    // Fixed when the plan is built, so a retried save updates the same routines.
    private var routineIDs: [UUID] = []
    private var saved: SavedRoutines?
    private var prefersRoutines = false
    // My Week's days win until the person answers the question about days again.
    private var hasChosenDays = false

    /// Setup backed by `dependencies`.
    public init(dependencies: OnboardingDependencies) {
        self.dependencies = dependencies
    }

    /// Whether the current screen has what it needs to move on.
    public var canContinue: Bool {
        switch step {
        case .goal: goal != nil
        case .experience: experience != nil
        case .days: !weekdays.isEmpty
        case .equipment: tier != nil
        case .welcome, .units, .plan: true
        }
    }

    /// Whether to mention that a new lifter progresses as well on three or four days as on five or six.
    public var suggestsFewerDays: Bool {
        experience == .new && weekdays.count >= Self.fewerDaysThreshold
    }

    /// Goals whose plans the person can look at instead.
    public var otherGoals: [TrainingGoal] {
        TrainingGoal.allCases.filter { $0 != planGoal }
    }

    /// Records the goal and moves on.
    public func choose(_ goal: TrainingGoal) {
        self.goal = goal
        advance()
    }

    /// Records the experience and moves on.
    public func choose(_ experience: TrainingExperience) {
        self.experience = experience
        advance()
    }

    /// Records the equipment; the person may still tick a pull-up bar before moving on.
    public func choose(_ tier: EquipmentTier) {
        self.tier = tier
        if tier == .fullGym { hasPullUpBar = false }
    }

    /// Records the unit and moves on to the plan.
    public func choose(_ unit: WeightUnit) {
        self.unit = unit
        advance()
    }

    /// The next screen, building the plan on the way to the last one.
    public func advance() {
        guard canContinue, let next = Step(rawValue: step.rawValue + 1) else { return }
        if step == .days { hasChosenDays = true }
        if next == .plan {
            planGoal = goal
            buildPlan()
        }
        step = next
    }

    /// The previous screen. A return visit never goes back to the welcome screen.
    public func back() {
        guard let previous = Step(rawValue: step.rawValue - 1), !(isRevisiting && previous == .welcome) else { return }
        step = previous
    }

    /// Opens setup again from Settings with the saved answers filled in: at `.plan` to find a
    /// plan for them, or at the first question to change them. With no saved answers, starts
    /// at the first question. `usingRoutines` turns on filling the week from saved routines.
    public func revisit(
        _ training: TrainingProfile?,
        unit: WeightUnit,
        at step: Step,
        usingRoutines: Bool = false
    ) {
        goal = training?.goal
        experience = training?.experience
        weekdays = training?.weekdays ?? Self.suggestedDays
        tier = training?.tier
        hasPullUpBar = training?.hasPullUpBar ?? false
        self.unit = unit
        isRevisiting = true
        hasChosenDays = false
        autofill = nil
        prefersRoutines = usingRoutines
        isFinished = false
        failure = nil
        guard training != nil, step == .plan else {
            self.step = .goal
            return
        }
        planGoal = goal
        buildPlan()
        self.step = .plan
    }

    /// Shows the plan for another goal with the same days and equipment.
    public func showPlan(for goal: TrainingGoal) {
        planGoal = goal
        buildPlan()
    }

    /// Starts the plan, asking first when My Week already has other workouts. A filled week was
    /// chosen day by day and can be undone, so it starts right away.
    public func requestStart() async {
        guard autofill == nil else {
            await startPlan()
            return
        }
        do {
            let current = try await WeekPlan.load(from: dependencies.routines)
            // Leaves out this plan's own routines, which a failed first try may have saved.
            if current.workoutDays.isSubset(of: Set(routineIDs.flatMap(current.weekdays(of:)))) {
                await startPlan()
            } else {
                asksToReplace = true
            }
        } catch {
            failure = .saveFailed
        }
    }

    /// Saves the plan as routines, makes them My Week, and saves the answers to the profile.
    /// Routines that were planned before stay saved.
    public func startPlan() async {
        guard let training = training(goal: planGoal) else { return }
        let revision = await dependencies.revisions.next()
        let (added, week) = autofill?.plan ?? presetPlan
        let routines = added.map { id, planned in
            Routine(id: id, name: dependencies.dayName(planned.day), exercises: planned.exercises, revision: revision)
        }
        do {
            let previous = try await dependencies.routines.plannedDays()
            try await dependencies.routines.save(routines, days: PlannedDay.week(week, revision: revision))
            replacedWeek = autofill == nil ? nil : ReplacedWeek(days: previous, added: routines)
        } catch {
            failure = .saveFailed
            return
        }
        await finish(training: training, unit: unit)
    }

    /// Keeps the answers but starts without a plan, for people who write their own.
    public func buildOwn() async {
        await finish(training: training(goal: goal), unit: unit)
    }

    /// Ends setup without answers; Settings can run it again.
    public func skip() async {
        await finish(training: nil, unit: nil)
    }

    private var presetPlan: (added: [UUID: PlannedRoutine], week: [Weekday: UUID]) {
        zip(plan, routineIDs).reduce(into: ([:], [:])) { preset, planned in
            preset.added[planned.1] = planned.0
            for weekday in planned.0.weekdays { preset.week[weekday] = planned.1 }
        }
    }

    private func training(goal: TrainingGoal?) -> TrainingProfile? {
        guard let goal, let experience, let tier else { return nil }
        return TrainingProfile(
            goal: goal,
            experience: experience,
            weekdays: weekdays,
            tier: tier,
            hasPullUpBar: hasPullUpBar
        )
    }

    private func buildPlan() {
        guard let training = training(goal: planGoal) else { return }
        plan = ProgramBuilder.plan(for: training, makeID: dependencies.makeID)
        routineIDs = plan.map { _ in dependencies.makeID() }
        if autofill != nil { autofill = makeDraft() }
    }

    /// Saves the profile; a skipped question leaves the stored answer as it was.
    private func finish(training: TrainingProfile?, unit: WeightUnit?) async {
        do {
            let revision = await dependencies.revisions.next()
            var profile =
                try await dependencies.profiles.profile()
                ?? UserProfile(id: dependencies.makeID(), weightUnit: self.unit, revision: revision)
            profile.weightUnit = unit ?? profile.weightUnit
            profile.training = training ?? profile.training
            profile.hasFinishedOnboarding = true
            profile.revision = revision
            try await dependencies.profiles.save(profile)
        } catch {
            failure = .saveFailed
            return
        }
        isFinished = true
    }
}

/// Filling the week from the person's own routines instead of the preset plan.
extension OnboardingModel {
    /// Whether there are saved routines that could fill the week.
    public var canUseRoutines: Bool { saved?.routines.isEmpty == false }

    /// Reads the saved routines, so the plan screen can offer to use them. First launch has none.
    public func loadRoutines() async {
        guard isRevisiting else { return }
        do {
            let week = try await WeekPlan.load(from: dependencies.routines)
            saved = SavedRoutines(
                routines: week.routines.filter { $0.versionOf == nil },
                workoutDays: week.workoutDays,
                catalog: try await ExerciseCatalog.load(from: dependencies.exercises)
            )
            useRoutines(prefersRoutines && canUseRoutines)
        } catch {
            failure = .loadFailed
        }
    }

    /// Fills the week from saved routines, or goes back to the preset plan.
    public func useRoutines(_ isOn: Bool) {
        prefersRoutines = isOn
        autofill = isOn ? makeDraft() : nil
    }

    /// Whether starting would plan at least one workout.
    public var canStart: Bool { autofill.map { !$0.plan.week.isEmpty } ?? true }

    /// Changes what one day of the filled week holds.
    public func choose(_ choice: AutofillDraft.Choice, on weekday: Weekday) {
        autofill?.set(choice, on: weekday)
    }

    /// Fills one day of the week with a workout from the preset plan.
    public func suggestWorkout(on weekday: Weekday) {
        autofill?.suggest(on: weekday, makeID: dependencies.makeID)
    }

    private func makeDraft() -> AutofillDraft? {
        guard let saved, var training = training(goal: planGoal) else { return nil }
        if !hasChosenDays, !saved.workoutDays.isEmpty { training.weekdays = saved.workoutDays }
        return AutofillDraft(routines: saved.routines, for: training, catalog: saved.catalog)
    }
}

/// What Find a Plan needs to fill a week from the person's own routines.
private struct SavedRoutines {
    let routines: [Routine]
    let workoutDays: Set<Weekday>
    let catalog: ExerciseCatalog
}
