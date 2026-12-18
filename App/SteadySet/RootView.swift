import DesignSystem
import Logging
import LoggingViewModels
import Routines
import RoutinesViewModels
import SwiftUI

/// Routines and History as tabs, with the workout in progress covering both.
struct RootView: View {
    @State private var routines: RoutineListModel
    @State private var history: HistoryModel
    @State private var log: WorkoutLogModel

    init(dependencies: AppDependencies) {
        _routines = State(initialValue: RoutineListModel(dependencies: dependencies.routines))
        _history = State(initialValue: HistoryModel(dependencies: dependencies.logging))
        _log = State(initialValue: WorkoutLogModel(dependencies: dependencies.logging))
    }

    var body: some View {
        TabView {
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
            HistoryView(model: history)
                .tabItem {
                    Label {
                        Text("tab.history")
                    } icon: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                }
        }
        .tint(Palette.accent)
        .fullScreenCover(isPresented: .constant(log.isActive)) {
            WorkoutLogView(model: log)
        }
        .task { await log.restore() }
    }
}
