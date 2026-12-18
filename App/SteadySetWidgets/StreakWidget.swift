import DesignSystem
import Snapshot
import SwiftUI
import WidgetKit

/// The daily streak, with this week's finished workout days on SteadySet's ring.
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
                SmallStreak(streak: streak, done: done, planned: planned)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("widget.streak.label \(streak) \(done) \(planned)"))
    }
}

private struct SmallStreak: View {
    let streak: Int
    let done: Int
    let planned: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            ZStack {
                ProgressRing(progress: Double(done) / Double(max(planned, 1)))
                Text("widget.week.fraction \(done) \(planned)")
                    .font(.setValue)
                    .foregroundStyle(Palette.primaryText)
                    .minimumScaleFactor(Self.fractionMinimumScale)
            }
            .frame(width: Size.streakRing, height: Size.streakRing)
            Spacer(minLength: 0)
            Text("widget.streak.caption")
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
            Text("widget.streak.days \(streak)")
                .font(.statValue)
                .foregroundStyle(Palette.primaryText)
                .minimumScaleFactor(Self.fractionMinimumScale)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    // Long streaks and two-digit fractions still fit the small widget.
    private static let fractionMinimumScale = 0.6
}
