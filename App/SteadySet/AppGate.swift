import DesignSystem
import LoggingViewModels
import Onboarding
import OnboardingViewModels
import Settings
import SwiftUI

/// Shows first-launch setup until it's finished or skipped, then the app. Erasing all data in
/// Settings starts setup over.
struct AppGate: View {
    private enum Stage {
        case loading, setup, ready
    }

    @State private var stage = Stage.loading
    @State private var onboarding: OnboardingModel
    @AppStorage(AppConfig.appearanceKey) private var appearance = Appearance.system
    private let dependencies: AppDependencies
    private let log: WorkoutLogModel

    init(dependencies: AppDependencies, log: WorkoutLogModel) {
        _onboarding = State(initialValue: OnboardingModel(dependencies: dependencies.onboarding))
        self.dependencies = dependencies
        self.log = log
    }

    // The link is handled here rather than in the app's screens because one that launches the
    // app arrives while the stage is still loading, before those screens exist.
    var body: some View {
        current
            .preferredColorScheme(appearance.colorScheme)
            .onOpenURL { url in
                guard let routineID = WorkoutLink.routineID(in: url) else { return }
                Task { await dependencies.startWorkout(routineID: routineID, in: log) }
            }
    }

    @ViewBuilder private var current: some View {
        switch stage {
        case .loading:
            Palette.background
                .ignoresSafeArea()
                .task { stage = await dependencies.needsSetup() ? .setup : .ready }
        case .setup:
            OnboardingView(model: onboarding)
                .onChange(of: onboarding.isFinished) { Task { await finishSetup() } }
        case .ready:
            RootView(dependencies: dependencies, log: log, appearance: $appearance) { Task { await startOver() } }
        }
    }

    private func startOver() async {
        // The store is empty now: the widgets drop old workouts and features fall back to the standard defaults.
        await dependencies.widgets.publish()
        await dependencies.refreshPreferences(after: "erasing")
        appearance = .system
        onboarding = OnboardingModel(dependencies: dependencies.onboarding)
        withAnimation(Motion.smooth) { stage = .setup }
    }

    private func finishSetup() async {
        await dependencies.refreshPreferences(after: "setup")
        withAnimation(Motion.smooth) { stage = .ready }
    }
}
