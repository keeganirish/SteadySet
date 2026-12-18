import ActivityKit
import AppIntents
import Foundation

/// The rest countdown shown on the Lock Screen and in the Dynamic Island.
struct RestActivityAttributes: ActivityAttributes {
    /// The current rest; changes when the person lengthens or shortens it.
    struct ContentState: Codable, Hashable {
        /// When the rest began, so the bar shows how much is left.
        let startedAt: Date
        /// When the rest ends.
        let endsAt: Date
    }
}

/// Ends the rest from the Live Activity. Runs in the app's process, which owns the timer.
struct SkipRestIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "intent.skipRest.title"
    static let isDiscoverable = false

    @MainActor
    func perform() async throws -> some IntentResult {
        await WidgetActions.skipRest?()
        return .result()
    }
}
