import DesignSystem
import Snapshot
import SwiftUI
import WidgetKit

/// This week as a row of days, each marked by what it came to.
struct WeekWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.week, provider: SummaryProvider()) { entry in
            WeekWidgetView(summary: entry.summary)
                .containerBackground(Palette.surface, for: .widget)
        }
        .configurationDisplayName(Text("widget.week.name"))
        .description(Text("widget.week.description"))
        .supportedFamilies([.systemMedium, .accessoryRectangular])
    }
}

private struct WeekWidgetView: View {
    let summary: SummarySnapshot.Entry?
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: family == .accessoryRectangular ? Spacing.xxSmall : Spacing.medium) {
            if family != .accessoryRectangular {
                header
            }
            HStack(spacing: Spacing.xxSmall) {
                ForEach(summary?.week ?? [], id: \.date) { day in
                    WeekDayColumn(day: day, isCompact: family == .accessoryRectangular)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private var header: some View {
        HStack {
            Text("widget.week.name")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.primaryText)
            Spacer(minLength: Spacing.small)
            if let summary {
                Text("widget.week.progress \(summary.done) \(summary.planned)")
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
    }
}

/// A weekday letter over a marker for what the day came to.
private struct WeekDayColumn: View {
    let day: SummarySnapshot.Day
    let isCompact: Bool

    var body: some View {
        VStack(spacing: Spacing.xxSmall) {
            Text(day.date, format: .dateTime.weekday(.narrow))
                .font(.caption2)
                .foregroundStyle(Palette.secondaryText)
            DayMarker(kind)
                .frame(width: markerSize, height: markerSize)
                .widgetAccentable(day.status == .trained || day.status == .due)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var markerSize: CGFloat { isCompact ? Size.compactDayMarker : Size.dayMarker }

    private var kind: DayMarker.Kind {
        switch day.status {
        case .trained: .done
        case .due: .due
        case .planned: .planned
        case .missed: .missed
        case .rest: .rest
        }
    }

    private var label: Text {
        let date = day.date.formatted(.dateTime.weekday(.wide))
        return switch day.status {
        case .trained: Text("widget.day.trained \(date)")
        case .due: Text("widget.day.due \(date)")
        case .planned: Text("widget.day.planned \(date)")
        case .missed: Text("widget.day.missed \(date)")
        case .rest: Text("widget.day.rest \(date)")
        }
    }
}
