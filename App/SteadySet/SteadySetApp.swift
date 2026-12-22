import DesignSystem
import LoggingViewModels
import SwiftUI

@main
struct SteadySetApp: App {
    /// Opened once at launch. A store that can't be opened is shown, never replaced, so a
    /// failed migration can't cost the person their history (D-05).
    /// The workout model lives as long as the app, not a view, because a widget's start
    /// action can launch the app in the background with no view at all.
    private let launch: Result<(AppDependencies, WorkoutLogModel), any Error>

    init() {
        launch = Result { try AppDependencies.live() }.map { ($0, WorkoutLogModel(dependencies: $0.logging)) }
        if case .success(let (dependencies, log)) = launch {
            WidgetActions.startWorkout = { await dependencies.startWorkout(routineID: $0, in: log) }
            WidgetActions.skipRest = {
                log.rest.skip()
                await log.rest.alertsSettled()
            }
            // No rest survives the app being closed, but its Live Activity does.
            log.rest.skip()
        }
    }

    var body: some Scene {
        WindowGroup {
            switch launch {
            case .success(let (dependencies, log)):
                // Outside the gate so setup and the workout cover inherit it, not only the tabs.
                AppGate(dependencies: dependencies, log: log)
                    .tint(Palette.accent)
                    .requestingRequiredAgeSignal()
            case .failure:
                ContentUnavailableView {
                    Label {
                        Text("store.unavailable.title")
                    } icon: {
                        Image(systemName: "externaldrive.badge.exclamationmark")
                    }
                } description: {
                    Text("store.unavailable.message")
                }
                .tint(Palette.accent)
            }
        }
    }
}
