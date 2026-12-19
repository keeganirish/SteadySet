import Dashboard
import DashboardViewModels
import DesignSystem
import Domain
import Logging
import LoggingViewModels
import Routines
import RoutinesViewModels
import Settings
import SettingsViewModels
import SwiftUI

/// Summary, Routines, History and Settings as tabs, with the workout in progress covering them.
struct RootView: View {
    @State private var summary: DashboardModel
    @State private var routines: RoutineListModel
    @State private var history: HistoryModel
    @State private var settings: SettingsModel
    private let log: WorkoutLogModel
    @Environment(\.scenePhase) private var scenePhase
    private let dependencies: AppDependencies
    private let onErase: () -> Void

    init(dependencies: AppDependencies, log: WorkoutLogModel, onErase: @escaping () -> Void) {
        _summary = State(initialValue: DashboardModel(dependencies: dependencies.dashboard))
        _routines = State(initialValue: RoutineListModel(dependencies: dependencies.routines))
        _history = State(initialValue: HistoryModel(dependencies: dependencies.logging))
        _settings = State(initialValue: SettingsModel(dependencies: dependencies.settings))
        self.log = log
        self.dependencies = dependencies
        self.onErase = onErase
    }

    var body: some View {
        TabView {
            DashboardView(model: summary, onStart: start)
                .tab("tab.summary", icon: "circle.circle")
            RoutineListView(model: routines, onStart: start)
                .tab("tab.routines", icon: "dumbbell")
            HistoryView(model: history)
                .tab("tab.history", icon: "clock.arrow.circlepath")
            SettingsView(model: settings)
                .tab("tab.settings", icon: "gearshape")
        }
        .tint(Palette.accent)
        .fullScreenCover(isPresented: .constant(log.isActive)) {
            WorkoutLogView(model: log)
        }
        .task {
            await log.restore()
            await dependencies.widgets.publish()
        }
        .onChange(of: settings.isErased) { onErase() }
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

    private func start(_ routine: Routine) {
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
