import ActivityKit
import DesignSystem
import SwiftUI
import WidgetKit

/// The rest countdown on the Lock Screen and in the Dynamic Island, with a Skip button.
struct RestActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestActivityAttributes.self) { context in
            RestBanner(state: context.state)
                .padding(Spacing.large)
                .activityBackgroundTint(Palette.surface)
        } dynamicIsland: { context in
            Self.island(context.state)
        }
    }

    private static func island(_ state: RestActivityAttributes.ContentState) -> DynamicIsland {
        DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                Label {
                    Text("liveActivity.rest.title")
                } icon: {
                    Image(systemName: "timer")
                }
                .foregroundStyle(Palette.accent)
            }
            DynamicIslandExpandedRegion(.trailing) {
                Countdown(state: state).font(.timer)
            }
            DynamicIslandExpandedRegion(.bottom) {
                SkipButton()
            }
        } compactLeading: {
            Image(systemName: "timer").foregroundStyle(Palette.accent)
        } compactTrailing: {
            Countdown(state: state).frame(maxWidth: Size.compactTimer)
        } minimal: {
            Image(systemName: "timer").foregroundStyle(Palette.accent)
        }
    }
}

private struct RestBanner: View {
    let state: RestActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            HStack(alignment: .firstTextBaseline) {
                Text("liveActivity.rest.title")
                    .font(.headline)
                    .foregroundStyle(Palette.secondaryText)
                Spacer(minLength: Spacing.small)
                Countdown(state: state)
                    .font(.timer)
                    .foregroundStyle(Palette.primaryText)
            }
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
