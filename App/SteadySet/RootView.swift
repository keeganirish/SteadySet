import Dashboard
import DashboardViewModels
import DesignSystem
import Logging
import LoggingViewModels
import Routines
import RoutinesViewModels
import SwiftUI

/// Summary, Routines and History as tabs, with the workout in progress covering them all.
struct RootView: View {
    @State private var dashboard: DashboardModel
    @State private var routines: RoutineListModel
    @State private var history: HistoryModel
    @State private var log: WorkoutLogModel

    init(dependencies: AppDependencies) {
        _dashboard = State(initialValue: DashboardModel(dependencies: dependencies.dashboard))
        _routines = State(initialValue: RoutineListModel(dependencies: dependencies.routines))
        _history = State(initialValue: HistoryModel(dependencies: dependencies.logging))
        _log = State(initialValue: WorkoutLogModel(dependencies: dependencies.logging))
    }

    var body: some View {
        TabView {
            summaryTab
            routinesTab
            historyTab
        }
        .tint(Palette.accent)
        .fullScreenCover(isPresented: .constant(log.isActive)) {
            WorkoutLogView(model: log)
        }
        .task { await log.restore() }
    }

    private var summaryTab: some View {
        DashboardView(model: dashboard) { routine in
            Task { await log.start(routine) }
        }
        // Reloads when a workout opens or closes, so a finished one shows straight away.
        .task(id: log.isActive) { await dashboard.load() }
        .tabItem {
            Label {
                Text("tab.summary")
            } icon: {
                Image(systemName: "chart.bar.fill")
            }
        }
    }

    private var routinesTab: some View {
        RoutineListView(model: routines) { routine in
            Task { await log.start(routine) }
        }
        .tabItem {
            Label {
                Text("tab.routines")
            } icon: {
                Image(systemName: "dumbbell")
            }
        }
    }

    private var historyTab: some View {
        HistoryView(model: history)
            .tabItem {
                Label {
                    Text("tab.history")
                } icon: {
                    Image(systemName: "clock.arrow.circlepath")
                }
            }
    }
}
