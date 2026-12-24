import DesignSystem
import OnboardingViewModels
import SwiftUI

/// First-launch setup: one question per screen, then the recommended plan.
public struct OnboardingView: View {
    @Bindable private var model: OnboardingModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    // Steps slide in from the side they will leave by, so Back reverses the path.
    @State private var isMovingBack = false
    private let onCancel: (() -> Void)?

    /// Setup driven by `model`; the app moves on once `model.isFinished` is set. `onCancel`
    /// adds a Cancel button, for a return visit from Settings.
    public init(model: OnboardingModel, onCancel: (() -> Void)? = nil) {
        self.model = model
        self.onCancel = onCancel
    }

    /// The current step with its progress bar and actions.
    public var body: some View {
        VStack(spacing: Spacing.large) {
            if model.step != .welcome {
                header
            }
            ScrollView {
                stepContent
                    .id(model.step)
                    .transition(stepTransition)
                    .padding(.horizontal, Spacing.large)
            }
            .scrollBounceBehavior(.basedOnSize)
            footer
                .padding(.horizontal, Spacing.large)
        }
        .padding(.vertical, Spacing.large)
        .background(Palette.background)
        .failureAlert($model.failure)
    }

    private var stepTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .push(from: isMovingBack ? .leading : .trailing)
    }

    private var header: some View {
        HStack(spacing: Spacing.medium) {
            backButton
            ProgressView(value: Double(model.step.rawValue), total: Double(OnboardingModel.Step.plan.rawValue))
                .tint(Palette.accent)
                .accessibilityLabel(Text("onboarding.progress", bundle: .module))
            if let onCancel {
                Button(action: onCancel) {
                    Text("onboarding.cancel", bundle: .module)
                }
                .tint(Palette.accent)
                .accessibilityIdentifier("onboarding.cancel")
            }
        }
        .padding(.horizontal, Spacing.small)
    }

    private var backButton: some View {
        Button {
            move(back: true) { model.back() }
        } label: {
            Label {
                Text("onboarding.back", bundle: .module)
            } icon: {
                Image(systemName: "chevron.backward")
            }
            .labelStyle(.iconOnly)
            .frame(minWidth: Size.minimumTapTarget, minHeight: Size.minimumTapTarget)
        }
        .disabled(model.isRevisiting && model.step == .goal)
        .accessibilityIdentifier("onboarding.back")
    }

    @ViewBuilder private var stepContent: some View {
        switch model.step {
        case .welcome: WelcomeStep()
        case .goal: GoalStep(model: model) { goal in move { model.choose(goal) } }
        case .experience: ExperienceStep(model: model) { level in move { model.choose(level) } }
        case .days: DaysStep(model: model)
        case .equipment: EquipmentStep(model: model)
        case .units: UnitsStep(model: model) { unit in move { model.choose(unit) } }
        case .plan: PlanStep(model: model)
        }
    }

    @ViewBuilder private var footer: some View {
        switch model.step {
        case .welcome:
            WelcomeActions(start: { move { model.advance() } }, skip: { await model.skip() })
        case .days, .equipment:
            Button {
                move { model.advance() }
            } label: {
                Text("onboarding.continue", bundle: .module)
                    .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accentFill)
            .disabled(!model.canContinue)
            .accessibilityIdentifier("onboarding.continue")
        case .plan:
            PlanActions(model: model)
        case .goal, .experience, .units:
            EmptyView()
        }
    }

    private func move(back: Bool = false, _ change: () -> Void) {
        isMovingBack = back
        withAnimation(reduceMotion ? Motion.smooth : Motion.snappy, change)
    }
}

extension View {
    /// Shows a failed save as an alert and clears it when dismissed.
    func failureAlert(_ failure: Binding<OnboardingFailure?>) -> some View {
        alert(
            Text(
                failure.wrappedValue == .loadFailed ? "onboarding.error.loadTitle" : "onboarding.error.title",
                bundle: .module
            ),
            isPresented: Binding(
                get: { failure.wrappedValue != nil },
                set: { isPresented in
                    if !isPresented { failure.wrappedValue = nil }
                }
            )
        ) {
            Button(role: .cancel) {
                failure.wrappedValue = nil
            } label: {
                Text("common.ok", bundle: .module)
            }
        } message: {
            Text(
                failure.wrappedValue == .loadFailed ? "onboarding.error.load" : "onboarding.error.save",
                bundle: .module
            )
        }
    }
}
