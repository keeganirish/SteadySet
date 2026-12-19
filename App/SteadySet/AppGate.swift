import DesignSystem
import LoggingViewModels
import OSLog
import Onboarding
import OnboardingViewModels
import SwiftUI

/// Shows first-launch setup until it's finished or skipped, then the app. Erasing all data in
/// Settings starts setup over.
struct AppGate: View {
    private enum Stage {
        case loading, setup, ready
    }

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "profile")

    @State private var stage = Stage.loading
    @State private var onboarding: OnboardingModel
    private let dependencies: AppDependencies
    private let log: WorkoutLogModel

    init(dependencies: AppDependencies, log: WorkoutLogModel) {
        _onboarding = State(initialValue: OnboardingModel(dependencies: dependencies.onboarding))
        self.dependencies = dependencies
        self.log = log
    }

    var body: some View {
        switch stage {
        case .loading:
            Palette.background
                .ignoresSafeArea()
                .task { stage = await dependencies.needsSetup() ? .setup : .ready }
        case .setup:
            OnboardingView(model: onboarding)
                .onChange(of: onboarding.isFinished) { Task { await finishSetup() } }
        case .ready:
            RootView(dependencies: dependencies, log: log) { Task { await startOver() } }
        }
    }

    private func startOver() async {
        // The store is empty now: the widgets drop old workouts and features fall back to the standard defaults.
        await dependencies.widgets.publish()
        do {
            try await dependencies.preferences.refresh()
        } catch {
            Self.logger.error("Profile unreadable after erasing: \(error.localizedDescription, privacy: .public)")
        }
        onboarding = OnboardingModel(dependencies: dependencies.onboarding)
        withAnimation(Motion.smooth) { stage = .setup }
    }

    private func finishSetup() async {
        do {
            try await dependencies.preferences.refresh()
        } catch {
            Self.logger.error("Profile unreadable after setup: \(error.localizedDescription, privacy: .public)")
        }
        withAnimation(Motion.smooth) { stage = .ready }
    }
}
