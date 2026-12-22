import Dashboard
import DashboardViewModels
import DesignSystem
import Domain
import Logging
import LoggingViewModels
import Onboarding
import OnboardingViewModels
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
                onFindPlan: { revisitSetup(at: .plan) }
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
            await dependencies.widgets.publish()
        }
        .sheet(isPresented: Binding(get: { revisit != nil }, set: { if !$0 { revisit = nil } })) {
            if let revisit {
                OnboardingView(model: revisit) { self.revisit = nil }
                    .onChange(of: revisit.isFinished) { Task { await finishRevisit() } }
            }
        }
        .onChange(of: settings.isErased) { onErase() }
        .onChange(of: settings.isRestored) { _, isRestored in
            if isRestored { Task { await reloadAll(after: "restoring a backup") } }
        }
        .onChange(of: log.isActive) {
            // Starting, finishing or discarding a workout changes the streak and what's due next.
            Task {
                await summary.load()
                await dependencies.widgets.publish()
            }
        }
        .onChange(of: isCovered) { _, isCovered in
            // The tab underneath doesn't reappear when the cover closes, so it would keep old
            // targets, and an end time corrected in the recap can move the workout to another day.
            if !isCovered { Task { await reloadAfterWorkout() } }
        }
        .failureAlert(launchFailure)
        .onChange(of: scenePhase) { _, phase in refresh(for: phase) }
    }

    /// Whether the workout or its recap is over the tabs.
    private var isCovered: Bool { log.isActive || log.recap != nil }

    /// A workout that couldn't start or be restored has no screen of its own to say so.
    private var launchFailure: Binding<LoggingFailure?> {
        Binding(get: { isCovered ? nil : log.failure }, set: { log.failure = $0 })
    }

    private func refresh(for phase: ScenePhase) {
        switch phase {
        // The day may have changed since the summary was worked out.
        case .active: Task { await summary.load() }
        // Routine edits reach the widgets when the person leaves the app.
        case .background: Task { await dependencies.widgets.publish() }
        default: break
        }
    }

    private func reloadAfterWorkout() async {
        await reloadLists()
        await summary.load()
        await dependencies.widgets.publish()
    }

    private func reloadLists() async {
        await routines.load()
        await history.load()
    }

    private func revisitSetup(at step: OnboardingModel.Step) {
        let model = OnboardingModel(dependencies: dependencies.onboarding)
        model.revisit(settings.training, unit: settings.unit, at: step)
        revisit = model
    }

    private func finishRevisit() async {
        revisit = nil
        // A new plan adds routines and may change the unit, so every screen reads again.
        await reloadAll(after: "revisiting setup")
    }

    private func reloadAll(after moment: String) async {
        await settings.load()
        await summary.load()
        await bodyWeight.load()
        await reloadLists()
        await dependencies.widgets.publish()
        await dependencies.refreshPreferences(after: moment)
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
