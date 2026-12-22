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
    /// at the first question.
    public func revisit(_ training: TrainingProfile?, unit: WeightUnit, at step: Step) {
        goal = training?.goal
        experience = training?.experience
        weekdays = training?.weekdays ?? Self.suggestedDays
        tier = training?.tier
        hasPullUpBar = training?.hasPullUpBar ?? false
        self.unit = unit
        isRevisiting = true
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

    /// Starts the plan, asking first when other routines are already on the schedule.
    public func requestStart() async {
        do {
            if try await otherScheduledRoutines().isEmpty {
                await startPlan(replacing: false)
            } else {
                asksToReplace = true
            }
        } catch {
            failure = .saveFailed
        }
    }

    /// Saves the plan as routines and the answers to the profile. When `replacing`, routines
    /// already on the schedule lose their days but stay in the list.
    public func startPlan(replacing: Bool) async {
        guard let training = training(goal: planGoal) else { return }
        do {
            for (planned, id) in zip(plan, routineIDs) {
                let routine = Routine(
                    id: id,
                    name: dependencies.dayName(planned.day),
                    exercises: planned.exercises,
                    weekdays: planned.weekdays,
                    revision: await dependencies.revisions.next()
                )
                try await dependencies.routines.save(routine)
            }
            if replacing { try await clearOldSchedule() }
        } catch {
            failure = .saveFailed
            return
        }
        await finish(training: training, unit: unit)
    }

    private func clearOldSchedule() async throws {
        for var routine in try await otherScheduledRoutines() {
            routine.weekdays = []
            routine.revision = await dependencies.revisions.next()
            try await dependencies.routines.save(routine)
        }
    }

    // Leaves out this plan's own routines, which a failed first try may have saved.
    private func otherScheduledRoutines() async throws -> [Routine] {
        try await dependencies.routines.routines().filter { !$0.weekdays.isEmpty && !routineIDs.contains($0.id) }
    }

    /// Keeps the answers but starts without a plan, for people who write their own.
    public func buildOwn() async {
        await finish(training: training(goal: goal), unit: unit)
    }

    /// Ends setup without answers; Settings can run it again.
    public func skip() async {
        await finish(training: nil, unit: nil)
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
