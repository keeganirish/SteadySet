import DesignSystem
import Domain
import SwiftUI

/// This week as a row of days, each marked by what it came to.
struct WeekCard: View {
    let week: [(day: Date, status: PlanDay)]

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                Text("dashboard.week.title", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                HStack(spacing: Spacing.xxSmall) {
                    ForEach(week.indices, id: \.self) { index in
                        DayColumn(day: week[index].day, status: week[index].status)
                    }
                }
            }
        }
    }
}

/// A weekday letter over a marker for what the day came to.
private struct DayColumn: View {
    let day: Date
    let status: PlanDay
    @ScaledMetric(relativeTo: .caption) private var markerSize = Size.dayMarker
    // The largest text sizes are wider than a seventh of the screen.
    private static let letterMinimumScale = 0.5

    var body: some View {
        VStack(spacing: Spacing.xSmall) {
            Text(day, format: .dateTime.weekday(.narrow))
                .font(.caption2)
                .foregroundStyle(Palette.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(Self.letterMinimumScale)
            DayMarker(kind)
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: markerSize)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var kind: DayMarker.Kind {
        switch status {
        case .trained: .done
        case .due: .due
        case .planned: .planned
        case .missed: .missed
        case .rest: .rest
        }
    }

    private var label: Text {
        let date = day.formatted(.dateTime.weekday(.wide))
        return switch status {
        case .trained: Text("dashboard.day.trained \(date)", bundle: .module)
        case .due: Text("dashboard.day.due \(date)", bundle: .module)
        case .planned: Text("dashboard.day.planned \(date)", bundle: .module)
        case .missed: Text("dashboard.day.missed \(date)", bundle: .module)
        case .rest: Text("dashboard.day.rest \(date)", bundle: .module)
        }
    }
}
