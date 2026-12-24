import ActivityKit
import DesignSystem
import SwiftUI
import WidgetKit

/// The rest countdown on the Lock Screen and in the Dynamic Island, with a Skip button.
///
/// The app can't remove the activity while it's suspended, so once the rest is over the system
/// marks it stale and it says so instead of standing at 0:00.
struct RestActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestActivityAttributes.self) { context in
            RestBanner(state: context.state, isOver: context.isStale)
                .padding(Spacing.large)
                .activityBackgroundTint(Palette.surface)
        } dynamicIsland: { context in
            Self.island(context.state, isOver: context.isStale)
        }
    }

    private static func island(_ state: RestActivityAttributes.ContentState, isOver: Bool) -> DynamicIsland {
        DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                Label {
                    RestTitle(isOver: isOver)
                } icon: {
                    Image(systemName: "timer")
                }
                .foregroundStyle(Palette.accent)
            }
            DynamicIslandExpandedRegion(.trailing) {
                if !isOver { Countdown(state: state).font(.timer) }
            }
            DynamicIslandExpandedRegion(.bottom) {
                if !isOver { SkipButton() }
            }
        } compactLeading: {
            Image(systemName: "timer").foregroundStyle(Palette.accent)
        } compactTrailing: {
            if isOver {
                Image(systemName: "checkmark").foregroundStyle(Palette.accent)
            } else {
                Countdown(state: state).frame(maxWidth: Size.compactTimer)
            }
        } minimal: {
            Image(systemName: "timer").foregroundStyle(Palette.accent)
        }
    }
}

private struct RestBanner: View {
    let state: RestActivityAttributes.ContentState
    let isOver: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            HStack(alignment: .firstTextBaseline) {
                RestTitle(isOver: isOver)
                    .font(.headline)
                    .foregroundStyle(Palette.secondaryText)
                Spacer(minLength: Spacing.small)
                if !isOver {
                    Countdown(state: state)
                        .font(.timer)
                        .foregroundStyle(Palette.primaryText)
                }
            }
            if !isOver {
                ProgressView(timerInterval: state.startedAt...state.endsAt, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(Palette.accent)
                SkipButton()
            }
        }
    }
}

/// "Rest" while it counts down, then the same words as the notification.
private struct RestTitle: View {
    let isOver: Bool

    var body: some View {
        if isOver {
            Text("liveActivity.rest.over")
        } else {
            Text("liveActivity.rest.title")
        }
    }
}

/// Counts down to the end of the rest on its own; the system updates it without the app.
private struct Countdown: View {
    let state: RestActivityAttributes.ContentState

    var body: some View {
        Text(timerInterval: state.startedAt...state.endsAt, countsDown: true)
            .monospacedDigit()
            .multilineTextAlignment(.trailing)
    }
}

private struct SkipButton: View {
    var body: some View {
        Button(intent: SkipRestIntent()) {
            Text("liveActivity.rest.skip")
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.bordered)
        .tint(Palette.accent)
    }
}
