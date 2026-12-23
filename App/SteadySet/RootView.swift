import Dashboard
import DashboardViewModels
import DesignSystem
import Domain
import Logging
import LoggingViewModels
import Onboarding
import OnboardingViewModels
import Places
import PlacesViewModels
import Routines
import RoutinesViewModels
import Settings
import SettingsViewModels
import SwiftUI

/// Summary, Routines, History and Settings as tabs, with the workout in progress covering them.
struct RootView: View {
    @State private var summary: DashboardModel
    @State private var bodyWeight: BodyWeightModel
    @State private var routines: RoutineListModel
    @State private var history: HistoryModel
    @State private var settings: SettingsModel
    // Setup opened again from Settings, while its sheet is up.
    @State private var revisit: OnboardingModel?
    @State private var isShowingPlaces = false
    @Binding private var appearance: Appearance
    private let log: WorkoutLogModel
    @Environment(\.scenePhase) private var scenePhase
    private let dependencies: AppDependencies
    private let onErase: () -> Void

    init(
        dependencies: AppDependencies,
        log: WorkoutLogModel,
        appearance: Binding<Appearance>,
        onErase: @escaping () -> Void
    ) {
        _summary = State(initialValue: DashboardModel(dependencies: dependencies.dashboard))
        _bodyWeight = State(initialValue: BodyWeightModel(dependencies: dependencies.bodyWeight))
        _routines = State(initialValue: RoutineListModel(dependencies: dependencies.routines))
        _history = State(initialValue: HistoryModel(dependencies: dependencies.logging))
        _settings = State(initialValue: SettingsModel(dependencies: dependencies.settings))
        _appearance = appearance
        self.log = log
        self.dependencies = dependencies
        self.onErase = onErase
    }

    var body: some View {
        TabView {
            DashboardView(model: summary, bodyWeight: bodyWeight) { start($0) }
                .tab("tab.summary", icon: "circle.circle")
            RoutineListView(model: routines, onStart: start)
                .tab("tab.routines", icon: "dumbbell")
            HistoryView(model: history) { past in
                Task { await log.start(repeating: past) }
            }
            .tab("tab.history", icon: "clock.arrow.circlepath")
            SettingsView(
                model: settings,
                appearance: $appearance,
                links: AppConfig.settingsLinks,
                onEditTraining: { revisitSetup(at: .goal) },
                onFindPlan: { revisitSetup(at: .plan) },
                onOpenPlaces: { isShowingPlaces = true }
            )
            .tab("tab.settings", icon: "gearshape")
        }
        .fullScreenCover(isPresented: .constant(isCovered)) {
            WorkoutLogView(model: log) { onPick in
                LogExercisePicker(dependencies: dependencies.routines, onPick: onPick)
            }
        }
        .task {
            await log.restore()
            await refresh(after: .launched)
        }
        .sheet(isPresented: Binding(get: { revisit != nil }, set: { if !$0 { revisit = nil } })) {
            if let revisit {
                OnboardingView(model: revisit) { self.revisit = nil }
                    .onChange(of: revisit.isFinished) { Task { await finishRevisit() } }
            }
        }
        .sheet(isPresented: $isShowingPlaces) {
            Task { await refresh(after: .placesClosed) }
        } content: {
            PlacesView(dependencies: dependencies.places)
        }
        .onChange(of: settings.isErased) { onErase() }
        .onChange(of: settings.isRestored) { _, isRestored in
            if isRestored { Task { await refresh(after: .backupRestored) } }
        }
        .onChange(of: log.isActive) {
            Task { await refresh(after: .workoutStartedOrEnded) }
        }
        .onChange(of: isCovered) { _, isCovered in
            if !isCovered { Task { await refresh(after: .workoutScreenClosed) } }
        }
        .failureAlert(launchFailure)
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: Task { await refresh(after: .cameForward) }
            case .background: Task { await refresh(after: .leftApp) }
            default: break
            }
        }
    }

    /// Whether the workout or its recap is over the tabs.
    private var isCovered: Bool { log.isActive || log.recap != nil }

    /// A workout that couldn't start or be restored has no screen of its own to say so.
    private var launchFailure: Binding<LoggingFailure?> {
        Binding(get: { isCovered ? nil : log.failure }, set: { log.failure = $0 })
    }

    private func refresh(after change: AppChange) async {
        for part in change.outdatedParts {
            await reload(part, after: change)
        }
    }

    private func reload(_ part: AppChange.Part, after change: AppChange) async {
        switch part {
        case .settings: await settings.load()
        case .summary: await summary.load()
        case .bodyWeight: await bodyWeight.load()
        case .routines: await routines.load()
        case .history: await history.load()
        case .widgets: await dependencies.widgets.publish()
        case .preferences: await dependencies.refreshPreferences(after: change.rawValue)
        }
    }

    private func revisitSetup(at step: OnboardingModel.Step) {
        let model = OnboardingModel(dependencies: dependencies.onboarding)
        model.revisit(settings.training, unit: settings.unit, at: step)
        revisit = model
    }

    private func finishRevisit() async {
        revisit = nil
        await refresh(after: .setupRevisited)
    }

    private func start(_ routine: Routine?) {
        Task { await log.start(routine) }
    }
}

extension View {
    /// A tab bar item with a localized title and an SF Symbol.
    func tab(_ title: LocalizedStringKey, icon: String) -> some View {
        tabItem {
            Label {
                Text(title)
            } icon: {
                Image(systemName: icon)
            }
        }
    }
}

/// The Routines exercise picker, kept for the life of the sheet so search text survives redraws.
private struct LogExercisePicker: View {
    @State private var model: ExercisePickerModel
    let onPick: (Exercise) -> Void

    init(dependencies: RoutinesDependencies, onPick: @escaping (Exercise) -> Void) {
        _model = State(initialValue: ExercisePickerModel(dependencies: dependencies))
        self.onPick = onPick
    }

    var body: some View {
        ExercisePickerView(model: model, onPick: onPick)
    }
}
