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

/// A weekday letter over a marker whose shape, not only its colour, says what the day came to.
private struct DayColumn: View {
    let day: Date
    let status: PlanDay
    @ScaledMetric(relativeTo: .caption) private var markerSize = Size.dayMarker

    var body: some View {
        VStack(spacing: Spacing.xSmall) {
            Text(day, format: .dateTime.weekday(.narrow))
                .font(.caption2)
                .foregroundStyle(Palette.secondaryText)
            marker
                .frame(width: markerSize, height: markerSize)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    @ViewBuilder private var marker: some View {
        switch status {
        case .trained:
            Circle().fill(Palette.accent)
        case .due:
            Circle().strokeBorder(Palette.accent, lineWidth: Size.ringStroke)
        case .planned:
            Circle().strokeBorder(Palette.secondaryText)
        case .missed:
            Image(systemName: "xmark")
                .accessibilityHidden(true)
                .font(.caption2.bold())
                .foregroundStyle(Palette.secondaryText)
        case .rest:
            Circle()
                .fill(Palette.secondaryText)
                .frame(width: Spacing.xSmall, height: Spacing.xSmall)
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
