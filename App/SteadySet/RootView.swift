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
    private let log: WorkoutLogModel
    @Environment(\.scenePhase) private var scenePhase
    private let dependencies: AppDependencies
    private let onErase: () -> Void

    init(dependencies: AppDependencies, log: WorkoutLogModel, onErase: @escaping () -> Void) {
        _summary = State(initialValue: DashboardModel(dependencies: dependencies.dashboard))
        _bodyWeight = State(initialValue: BodyWeightModel(dependencies: dependencies.bodyWeight))
        _routines = State(initialValue: RoutineListModel(dependencies: dependencies.routines))
        _history = State(initialValue: HistoryModel(dependencies: dependencies.logging))
        _settings = State(initialValue: SettingsModel(dependencies: dependencies.settings))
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
                links: AppConfig.settingsLinks,
                onEditTraining: { revisitSetup(at: .goal) },
                onFindPlan: { revisitSetup(at: .plan) }
            )
            .tab("tab.settings", icon: "gearshape")
        }
        .tint(Palette.accent)
        .fullScreenCover(isPresented: .constant(log.isActive || log.recap != nil)) {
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
        .onOpenURL { url in
            guard let routineID = WorkoutLink.routineID(in: url) else { return }
            Task { await dependencies.startWorkout(routineID: routineID, in: log) }
        }
        .onChange(of: scenePhase) { _, phase in
            // Routine edits reach the widgets when the person leaves the app.
            if phase == .background { Task { await dependencies.widgets.publish() } }
        }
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
        await routines.load()
        await history.load()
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
