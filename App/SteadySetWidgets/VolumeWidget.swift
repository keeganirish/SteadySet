import DesignSystem
import Snapshot
import SwiftUI
import WidgetKit

/// Weight lifted this week, with the weeks before it as bars for comparison.
struct VolumeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.volume, provider: SummaryProvider()) { entry in
            VolumeWidgetView(date: entry.date, progress: entry.progress)
                .containerBackground(Palette.surface, for: .widget)
        }
        .configurationDisplayName(Text("widget.volume.name"))
        .description(Text("widget.volume.description"))
        .supportedFamilies([.systemMedium])
    }
}

private struct VolumeWidgetView: View {
    // Six weeks show a trend without making each bar too thin to read.
    private static let shownWeeks = 6
    private static let wholeNumber = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(0))

    let date: Date
    let progress: ProgressSnapshot?

    var body: some View {
        let weeks = progress?.weeks(endingAt: date, count: Self.shownWeeks) ?? []
        let unit = progress?.unit.symbol ?? Text("widget.unit.pounds")
        HStack(alignment: .bottom, spacing: Spacing.large) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text("widget.volume.name")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                Spacer(minLength: 0)
                Text("widget.volume.caption")
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                Text(
                    "widget.volume.value \(weeks.last?.volume ?? 0, format: Self.wholeNumber) \(unit)"
                )
                .font(.statValue)
                .foregroundStyle(Palette.primaryText)
                .minimumScaleFactor(Self.minimumScale)
            }
            VolumeBars(weeks: weeks)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label(weeks, unit: unit))
    }

    private func label(_ weeks: [ProgressSnapshot.Week], unit: Text) -> Text {
        let format = Self.wholeNumber
        let current = weeks.last?.volume ?? 0
        let previous = weeks.dropLast().last?.volume ?? 0
        return Text("widget.volume.label \(current, format: format) \(unit) \(previous, format: format) \(unit)")
    }

    // Large weekly totals in pounds still fit beside the bars.
    private static let minimumScale = 0.6
}

/// One bar per week, scaled to the heaviest; the current week in the accent colour.
private struct VolumeBars: View {
    let weeks: [ProgressSnapshot.Week]

    var body: some View {
        let heaviest = max(weeks.map(\.volume).max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: Spacing.xSmall) {
            ForEach(Array(weeks.enumerated()), id: \.element.start) { index, week in
                VStack(spacing: Spacing.xxSmall) {
                    GeometryReader { proxy in
                        RoundedRectangle(cornerRadius: Spacing.xSmall, style: .continuous)
                            .fill(index == weeks.count - 1 ? Palette.accent : Palette.completedSurface)
                            .frame(height: max(proxy.size.height * week.volume / heaviest, Spacing.xxSmall))
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                    Text(week.start, format: .dateTime.day())
                        .font(.caption2)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
        }
    }
}
