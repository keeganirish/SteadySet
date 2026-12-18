import DesignSystem
import SwiftUI

@main
struct SteadySetApp: App {
    /// Opened once at launch. A store that can't be opened is shown, never replaced, so a
    /// failed migration can't cost the person their history (D-05).
    private let dependencies: Result<AppDependencies, any Error>

    init() {
        dependencies = Result { try AppDependencies.live() }
    }

    var body: some Scene {
        WindowGroup {
            switch dependencies {
            case .success(let dependencies):
                RootView(dependencies: dependencies)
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
