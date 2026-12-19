import DesignSystem
import LoggingViewModels
import OSLog
import Onboarding
import OnboardingViewModels
import SwiftUI

/// Shows first-launch setup until it's finished or skipped, then the app.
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
            RootView(dependencies: dependencies, log: log)
        }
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
