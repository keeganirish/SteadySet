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
    private enum Screen {
        case summary, routines, history, settings
    }

    @State private var screen = Screen.summary
    @State private var summary: DashboardModel
    @State private var bodyWeight: BodyWeightModel
    @State private var routines: RoutineListModel
    @State private var history: HistoryModel
    @State private var settings: SettingsModel
    // Setup opened again from Settings, while its sheet is up.
    @State private var revisit: OnboardingModel?
    @State private var isShowingPlaces = false
    @State private var switching: PlaceSwitch?
    // A friend's workouts, while their sheet is up.
    @State private var received: ReceivedWorkoutsModel?
    // An unfinished workout is known only after this, and links wait for it.
    @State private var hasRestored = false
    @Binding private var appearance: Appearance
    @Binding private var receivedLink: URL?
    private let log: WorkoutLogModel
    @Environment(\.scenePhase) private var scenePhase
    private let dependencies: AppDependencies
    private let onErase: () -> Void

    init(
        dependencies: AppDependencies,
        log: WorkoutLogModel,
        appearance: Binding<Appearance>,
        receivedLink: Binding<URL?>,
        onErase: @escaping () -> Void
    ) {
        _summary = State(initialValue: DashboardModel(dependencies: dependencies.dashboard))
        _bodyWeight = State(initialValue: BodyWeightModel(dependencies: dependencies.bodyWeight))
        _routines = State(initialValue: RoutineListModel(dependencies: dependencies.routines))
        _history = State(initialValue: HistoryModel(dependencies: dependencies.logging))
        _settings = State(initialValue: SettingsModel(dependencies: dependencies.settings))
        _appearance = appearance
        _receivedLink = receivedLink
        self.log = log
        self.dependencies = dependencies
        self.onErase = onErase
    }

    var body: some View {
        TabView(selection: $screen) {
            summaryTab
                .tag(Screen.summary)
            routinesTab
                .tag(Screen.routines)
            HistoryView(model: history) { past in
                Task { await log.start(repeating: past) }
            }
            .tab("tab.history", icon: "clock.arrow.circlepath")
            .tag(Screen.history)
            SettingsView(
                model: settings,
                appearance: $appearance,
                links: AppConfig.settingsLinks,
                onEditTraining: { revisitSetup(at: .goal) },
                onFindPlan: { revisitSetup(at: .plan) },
                onOpenPlaces: { isShowingPlaces = true }
            )
            .tab("tab.settings", icon: "gearshape")
            .tag(Screen.settings)
        }
        .fullScreenCover(isPresented: .constant(isCovered), onDismiss: openReceivedLink) {
            WorkoutLogView(model: log) { onPick in
                LogExercisePicker(dependencies: dependencies.routines, onPick: onPick)
            } placeForm: { routine, day in
                SwitchPlaceView(routine, on: day, dependencies: dependencies.places) { version in
                    Task { await log.trainElsewhere(with: version) }
                }
            }
        }
        .task {
            await log.restore()
            hasRestored = true
            openReceivedLink()
            await refresh(after: .launched)
        }
        .sheet(
            isPresented: Binding(get: { revisit != nil }, set: { if !$0 { revisit = nil } }),
            onDismiss: openReceivedLink
        ) {
            if let revisit {
                OnboardingView(model: revisit) { self.revisit = nil }
                    .onChange(of: revisit.isFinished) { Task { await finishRevisit() } }
            }
        }
        .modifier(
            PlaceSheets(isShowingPlaces: $isShowingPlaces, switching: $switching, dependencies: dependencies.places) {
                await refresh(after: .placesClosed)
            }
        )
        .sheet(item: $received) { workouts in
            ReceivedWorkoutsView(model: workouts, safetyPage: AppConfig.settingsLinks.safety) { replaced in
                Task { await finishReceiving(replaced) }
            }
        }
        .onChange(of: receivedLink) { openReceivedLink() }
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

    private var summaryTab: some View {
        DashboardView(
            model: summary,
            bodyWeight: bodyWeight,
            onStart: { start($0) },
            onSwitchPlace: switchPlace
        )
        .tab("tab.summary", icon: "circle.circle")
    }

    private var routinesTab: some View {
        RoutineListView(
            model: routines,
            onStart: start,
            onSwitchPlace: switchPlace,
            onAutofill: { revisitSetup(at: .plan, usingRoutines: true) }
        )
        .tab("tab.routines", icon: "dumbbell")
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

    private func revisitSetup(at step: OnboardingModel.Step, usingRoutines: Bool = false) {
        let model = OnboardingModel(dependencies: dependencies.onboarding)
        model.revisit(settings.training, unit: settings.unit, at: step, usingRoutines: usingRoutines)
        revisit = model
    }

    private func finishRevisit() async {
        let replacedWeek = revisit?.replacedWeek
        revisit = nil
        await refresh(after: .setupRevisited)
        guard let replacedWeek else { return }
        // The new week and its Undo are on this tab, wherever Find a Plan was opened from.
        screen = .routines
        routines.offerUndo(of: .autofilled(replacedWeek))
    }

    /// Shows a friend's workouts once no workout or setup is in the way.
    private func openReceivedLink() {
        guard hasRestored, !isCovered, revisit == nil, let link = receivedLink else { return }
        receivedLink = nil
        received = ReceivedWorkoutsModel(link: link, dependencies: dependencies.routines)
    }

    private func finishReceiving(_ replaced: ReplacedWeek) async {
        received = nil
        await refresh(after: .workoutsReceived)
        // The new routines and Undo are on this tab.
        screen = .routines
        routines.offerUndo(of: .received(replaced))
    }

    private func switchPlace(of routine: Routine, on day: Date) {
        switching = PlaceSwitch(routine: routine, day: day)
    }

    private func start(_ routine: Routine?) {
        Task { await log.start(routine) }
    }
}

/// A routine and the date to move to another place.
private struct PlaceSwitch: Identifiable {
    let routine: Routine
    let day: Date

    var id: Date { day }
}

/// The list of places, and the form that moves one day to another place.
private struct PlaceSheets: ViewModifier {
    @Binding var isShowingPlaces: Bool
    @Binding var switching: PlaceSwitch?
    let dependencies: PlacesDependencies
    let onChange: @MainActor () async -> Void

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isShowingPlaces) {
                Task { await onChange() }
            } content: {
                PlacesView(dependencies: dependencies)
            }
            .sheet(item: $switching) { change in
                SwitchPlaceView(change.routine, on: change.day, dependencies: dependencies) { _ in
                    Task { await onChange() }
                }
            }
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
