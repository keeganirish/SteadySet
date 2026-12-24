import ActivityKit
import Foundation
import LoggingViewModels
import OSLog

/// Shows the rest countdown as a Live Activity while it runs, and removes it when the rest ends
/// or is skipped. Keeps no reference to the activity: ActivityKit's own list is the one source,
/// which also picks up a rest left over from a previous launch.
struct RestLiveActivity: RestAlerts {
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "rest-activity")

    func schedule(_ rest: DateInterval) async {
        let state = RestActivityAttributes.ContentState(startedAt: rest.start, endsAt: rest.end)
        let content = ActivityContent(state: state, staleDate: rest.end)
        if let current = Activity<RestActivityAttributes>.activities.first {
            await current.update(content)
            return
        }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        do {
            _ = try Activity.request(attributes: RestActivityAttributes(), content: content)
        } catch {
            Self.logger.error("Rest Live Activity not started: \(error.localizedDescription, privacy: .public)")
        }
    }

    func cancel() async {
        await end()
    }

    func play() async {
        await end()
    }

    private func end() async {
        for activity in Activity<RestActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}

/// Sends each rest change to every alert, in order.
struct RestAlertGroup: RestAlerts {
    let members: [any RestAlerts]

    func schedule(_ rest: DateInterval) async {
        for member in members { await member.schedule(rest) }
    }

    func cancel() async {
        for member in members { await member.cancel() }
    }

    func play() async {
        for member in members { await member.play() }
    }
}
