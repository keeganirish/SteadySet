import DesignSystem
import Snapshot
import SwiftUI
import WidgetKit

/// The daily streak, in the middle of this week's ring.
struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.streak, provider: SummaryProvider()) { entry in
            StreakWidgetView(summary: entry.summary)
                .containerBackground(Palette.surface, for: .widget)
        }
        .configurationDisplayName(Text("widget.streak.name"))
        .description(Text("widget.streak.description"))
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}

private struct StreakWidgetView: View {
    let summary: SummarySnapshot.Entry?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let streak = summary?.streak ?? 0
        let done = summary?.done ?? 0
        let planned = summary?.planned ?? 0
        Group {
            if family == .accessoryCircular {
                Gauge(value: Double(done), in: 0...Double(max(planned, 1))) {
                    Text("widget.streak.caption")
                } currentValueLabel: {
                    Text(streak, format: .number)
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .widgetAccentable()
            } else {
                SmallStreak(streak: streak, week: summary?.week ?? [])
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("widget.streak.label \(streak) \(done) \(planned)"))
    }
}

private struct SmallStreak: View {
    let streak: Int
    let week: [SummarySnapshot.Day]

    var body: some View {
        ZStack {
            WeekRing(days: week.map(\.status.marker), lineWidth: Size.weekRingStroke)
                .widgetAccentable()
            VStack(spacing: Spacing.xxSmall) {
                Text(streak, format: .number)
                    .font(.statValue)
                    .foregroundStyle(Palette.primaryText)
                Text("widget.streak.caption")
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            .lineLimit(1)
            .minimumScaleFactor(Self.minimumScale)
            .padding(Size.weekRingStroke + Spacing.medium)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // Long streaks still fit inside the ring.
    private static let minimumScale = 0.6
}
