import DesignSystem
import Domain
import OnboardingViewModels
import SwiftUI

/// The recommended week: each routine with its days and exercises, and how hard to push.
struct PlanStep: View {
    let model: OnboardingModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            StepTitle(title: "onboarding.plan.title", detail: detail)
            if model.canUseRoutines {
                Toggle(isOn: usesRoutines) {
                    Text("onboarding.plan.useRoutines", bundle: .module)
                }
                .tint(Palette.accentFill)
                .accessibilityIdentifier("onboarding.plan.useRoutines")
            }
            if let draft = model.autofill {
                AutofillWeek(model: model, draft: draft)
            } else {
                presetPlan
            }
        }
        .task { await model.loadRoutines() }
    }

    private var detail: LocalizedStringKey {
        if model.autofill != nil { return "onboarding.plan.autofillDetail" }
        return model.planGoal?.effortCue ?? "onboarding.plan.detail"
    }

    private var usesRoutines: Binding<Bool> {
        Binding(
            get: { model.autofill != nil },
            set: { isOn in withAnimation(Motion.smooth) { model.useRoutines(isOn) } }
        )
    }

    @ViewBuilder private var presetPlan: some View {
        ForEach(model.plan, id: \.day) { routine in
            PlannedRoutineCard(routine: routine)
        }
        Text("onboarding.plan.firstSession", bundle: .module)
            .font(.footnote)
            .foregroundStyle(Palette.secondaryText)
    }
}

private struct PlannedRoutineCard: View {
    let routine: PlannedRoutine
    @Environment(\.calendar) private var calendar

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(verbatim: routine.day.localizedName)
                .font(.headline)
                .foregroundStyle(Palette.primaryText)
            Text(verbatim: weekdayNames)
                .font(.subheadline)
                .foregroundStyle(Palette.accent)
            ForEach(routine.exercises) { exercise in
                ExerciseLine(exercise: exercise)
            }
        }
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: .rect(cornerRadius: Radius.large, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var weekdayNames: String {
        routine.weekdays
            .sorted { $0.rawValue < $1.rawValue }
            .map { calendar.shortStandaloneWeekdaySymbols[$0.rawValue - 1] }
            .formatted(.list(type: .and, width: .narrow))
    }
}

private struct ExerciseLine: View {
    private static let names = Dictionary(uniqueKeysWithValues: ExerciseLibrary.exercises.map { ($0.id, $0.name) })
    let exercise: RoutineExercise

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(verbatim: Self.names[exercise.exerciseID] ?? "")
                .foregroundStyle(Palette.primaryText)
            Spacer(minLength: Spacing.small)
            dose
                .foregroundStyle(Palette.secondaryText)
                .monospacedDigit()
        }
        .font(.subheadline)
    }

    private var dose: Text {
        let sets = exercise.targetSets
        let low = exercise.repRange.lowerBound
        let high = exercise.repRange.upperBound
        guard let rest = exercise.rest else {
            return Text("onboarding.plan.dose \(sets) \(low) \(high)", bundle: .module)
        }
        let restText = rest.formatted(.time(pattern: .minuteSecond))
        return Text("onboarding.plan.doseRest \(sets) \(low) \(high) \(restText)", bundle: .module)
    }
}

/// Start the plan, look at another goal's plan, or build routines by hand.
struct PlanActions: View {
    @Bindable var model: OnboardingModel

    var body: some View {
        VStack(spacing: Spacing.small) {
            startButton
            HStack {
                otherPlans
                Spacer()
                Button {
                    Task { await model.buildOwn() }
                } label: {
                    Text(buildOwnTitle, bundle: .module)
                }
                .accessibilityIdentifier("onboarding.plan.buildOwn")
            }
            .tint(Palette.accent)
            .frame(minHeight: Size.minimumTapTarget)
        }
    }

    // On a return visit the person already has routines, so this only saves the answers.
    private var buildOwnTitle: LocalizedStringKey {
        model.isRevisiting ? "onboarding.plan.keepRoutines" : "onboarding.plan.buildOwn"
    }

    private var startButton: some View {
        Button {
            Task { await model.requestStart() }
        } label: {
            Text("onboarding.plan.start", bundle: .module)
                .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
        }
        .buttonStyle(.borderedProminent)
        .tint(Palette.accentFill)
        .disabled(!model.canStart)
        .accessibilityIdentifier("onboarding.plan.start")
        .confirmationDialog(
            Text("onboarding.plan.replace.title", bundle: .module),
            isPresented: $model.asksToReplace,
            titleVisibility: .visible
        ) {
            Button {
                Task { await model.startPlan() }
            } label: {
                Text("onboarding.plan.replace.confirm", bundle: .module)
            }
        } message: {
            Text("onboarding.plan.replace.message", bundle: .module)
        }
    }

    private var otherPlans: some View {
        Menu {
            ForEach(model.otherGoals, id: \.self) { goal in
                Button {
                    withAnimation(Motion.smooth) { model.showPlan(for: goal) }
                } label: {
                    Text(goal.title, bundle: .module)
                }
            }
        } label: {
            Text("onboarding.plan.other", bundle: .module)
        }
        .accessibilityIdentifier("onboarding.plan.other")
    }
}

extension ProgramDay {
    /// The routine name a preset day is saved under.
    public var localizedName: String {
        // Built as a literal key: interpolating into a LocalizationValue would look up a format key instead.
        String(localized: String.LocalizationValue(stringLiteral: "onboarding.day." + rawValue), bundle: .module)
    }
}

extension TrainingGoal {
    var effortCue: LocalizedStringKey {
        switch self {
        case .muscle: "onboarding.effort.muscle"
        case .strength: "onboarding.effort.strength"
        case .athletic: "onboarding.effort.athletic"
        case .general: "onboarding.effort.general"
        }
    }
}
