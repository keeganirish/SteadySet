import Dashboard
import DashboardViewModels
import DesignSystem
import Domain
import Logging
import LoggingViewModels
import Routines
import RoutinesViewModels
import SwiftUI

/// Summary, Routines and History as tabs, with the workout in progress covering them.
struct RootView: View {
    @State private var summary: DashboardModel
    @State private var routines: RoutineListModel
    @State private var history: HistoryModel
    @State private var log: WorkoutLogModel
    @Environment(\.scenePhase) private var scenePhase
    private let widgets: WidgetSnapshots

    init(dependencies: AppDependencies) {
        _summary = State(initialValue: DashboardModel(dependencies: dependencies.dashboard))
        _routines = State(initialValue: RoutineListModel(dependencies: dependencies.routines))
        _history = State(initialValue: HistoryModel(dependencies: dependencies.logging))
        _log = State(initialValue: WorkoutLogModel(dependencies: dependencies.logging))
        widgets = dependencies.widgets
    }

    var body: some View {
        TabView {
            DashboardView(model: summary, onStart: start)
                .tab("tab.summary", icon: "circle.circle")
            RoutineListView(model: routines, onStart: start)
                .tab("tab.routines", icon: "dumbbell")
            HistoryView(model: history)
                .tab("tab.history", icon: "clock.arrow.circlepath")
        }
        .tint(Palette.accent)
        .fullScreenCover(isPresented: .constant(log.isActive)) {
            WorkoutLogView(model: log)
        }
        .task {
            await log.restore()
            await widgets.publish()
        }
        .onChange(of: log.isActive) {
            // Starting, finishing or discarding a workout changes the streak and what's due next.
            Task {
                await summary.load()
                await widgets.publish()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // Routine edits reach the widgets when the person leaves the app.
            if phase == .background { Task { await widgets.publish() } }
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
