import DesignSystem
import Snapshot
import SwiftUI
import WidgetKit

/// A weekday letter over a marker for what the day came to.
struct WeekDayColumn: View {
    let day: SummarySnapshot.Day
    let isCompact: Bool

    var body: some View {
        VStack(spacing: Spacing.xxSmall) {
            Text(day.date, format: .dateTime.weekday(.narrow))
                .font(.caption2)
                .foregroundStyle(Palette.secondaryText)
            DayMarker(day.status.marker)
                .frame(width: markerSize, height: markerSize)
                .widgetAccentable(day.status == .trained || day.status == .due)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var markerSize: CGFloat { isCompact ? Size.compactDayMarker : Size.dayMarker }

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

extension SummarySnapshot.DayStatus {
    var marker: DayMarker.Kind {
        switch self {
        case .trained: .done
        case .due: .due
        case .planned: .planned
        case .missed: .missed
        case .rest: .rest
        }
    }
}
