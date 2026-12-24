import DesignSystem
import Domain
import OnboardingViewModels
import SwiftUI

/// A screen's question and the line that explains why it's asked.
struct StepTitle: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(title, bundle: .module)
                .font(.largeTitle.bold())
                .foregroundStyle(Palette.primaryText)
                .accessibilityAddTraits(.isHeader)
            Text(detail, bundle: .module)
                .font(.body)
                .foregroundStyle(Palette.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, Spacing.small)
    }
}

struct WelcomeStep: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            Image(systemName: "dumbbell.fill")
                .font(.largeTitle)
                .foregroundStyle(Palette.accent)
                .accessibilityHidden(true)
            StepTitle(title: "onboarding.welcome.title", detail: "onboarding.welcome.detail")
            Text("onboarding.welcome.safety", bundle: .module)
                .font(.subheadline)
                .foregroundStyle(Palette.primaryText)
                .accessibilityIdentifier("onboarding.safety")
        }
        .padding(.top, Spacing.large)
    }
}

struct WelcomeActions: View {
    let start: () -> Void
    let skip: () async -> Void

    var body: some View {
        VStack(spacing: Spacing.small) {
            Button(action: start) {
                Text("onboarding.welcome.start", bundle: .module)
                    .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accentFill)
            .accessibilityIdentifier("onboarding.start")
            Button {
                Task { await skip() }
            } label: {
                Text("onboarding.welcome.skip", bundle: .module)
                    .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
            }
            .tint(Palette.accent)
            .accessibilityIdentifier("onboarding.skip")
        }
    }
}

struct GoalStep: View {
    let model: OnboardingModel
    let choose: (TrainingGoal) -> Void

    var body: some View {
        VStack(spacing: Spacing.medium) {
            StepTitle(title: "onboarding.goal.title", detail: "onboarding.goal.detail")
            ForEach(TrainingGoal.allCases, id: \.self) { goal in
                OptionCard(
                    title: goal.title,
                    detail: goal.detail,
                    isSelected: model.goal == goal,
                    identifier: "onboarding.goal.\(goal.rawValue)"
                ) { choose(goal) }
            }
        }
    }
}

struct ExperienceStep: View {
    let model: OnboardingModel
    let choose: (TrainingExperience) -> Void

    var body: some View {
        VStack(spacing: Spacing.medium) {
            StepTitle(title: "onboarding.experience.title", detail: "onboarding.experience.detail")
            ForEach(TrainingExperience.allCases, id: \.self) { experience in
                OptionCard(
                    title: experience.title,
                    detail: experience.detail,
                    isSelected: model.experience == experience,
                    identifier: "onboarding.experience.\(experience.rawValue)"
                ) { choose(experience) }
            }
        }
    }
}

struct DaysStep: View {
    @Bindable var model: OnboardingModel

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            StepTitle(title: "onboarding.days.title", detail: "onboarding.days.detail")
            WeekdayPicker(selection: Set(model.weekdays.map(\.rawValue)), identifier: "onboarding.day") { day in
                guard let weekday = Weekday(rawValue: day) else { return }
                if model.weekdays.remove(weekday) == nil {
                    model.weekdays.insert(weekday)
                }
            }
            if model.suggestsFewerDays {
                Text("onboarding.days.fewer", bundle: .module)
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityIdentifier("onboarding.days.fewer")
            }
        }
    }
}

struct EquipmentStep: View {
    @Bindable var model: OnboardingModel

    var body: some View {
        VStack(spacing: Spacing.medium) {
            StepTitle(title: "onboarding.equipment.title", detail: "onboarding.equipment.detail")
            ForEach(EquipmentTier.allCases, id: \.self) { tier in
                OptionCard(
                    title: tier.title,
                    detail: tier.detail,
                    isSelected: model.tier == tier,
                    identifier: "onboarding.equipment.\(tier.rawValue)"
                ) { model.choose(tier) }
            }
            if let tier = model.tier, tier != .fullGym {
                Toggle(isOn: $model.hasPullUpBar) {
                    Text("onboarding.equipment.pullUpBar", bundle: .module)
                }
                .tint(Palette.accent)
                .padding(Spacing.large)
                .background(Palette.surface, in: .rect(cornerRadius: Radius.large, style: .continuous))
                .accessibilityIdentifier("onboarding.equipment.pullUpBar")
            }
        }
    }
}

struct UnitsStep: View {
    let model: OnboardingModel
    let choose: (WeightUnit) -> Void

    var body: some View {
        VStack(spacing: Spacing.medium) {
            StepTitle(title: "onboarding.units.title", detail: "onboarding.units.detail")
            ForEach([WeightUnit.pounds, .kilograms], id: \.self) { unit in
                OptionCard(
                    title: unit.title,
                    isSelected: model.unit == unit,
                    identifier: "onboarding.units.\(unit.rawValue)"
                ) { choose(unit) }
            }
        }
    }
}
