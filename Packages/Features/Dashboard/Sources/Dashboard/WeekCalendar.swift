import DesignSystem
import Domain
import SwiftUI

/// Recent weeks as rows of days: filled where a workout happened, with each finished week's
/// outcome at the end of its row.
struct WeekCalendar: View {
    let weeks: [StreakWeek]

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                Text("dashboard.calendar.title", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                Grid(horizontalSpacing: Spacing.small, verticalSpacing: Spacing.small) {
                    if let first = weeks.first {
                        weekdayHeader(first)
                    }
                    ForEach(weeks, id: \.days.first?.date) { week in
                        WeekRow(week: week)
                    }
                }
            }
        }
    }

    private func weekdayHeader(_ week: StreakWeek) -> some View {
        GridRow {
            ForEach(week.days, id: \.date) { day in
                Text(day.date, format: .dateTime.weekday(.narrow))
                    .font(.caption2)
                    .foregroundStyle(Palette.secondaryText)
                    .frame(width: Size.calendarDay)
            }
            Color.clear.frame(width: Size.calendarDay, height: 0)
        }
        .accessibilityHidden(true)
    }
}

private struct WeekRow: View {
    let week: StreakWeek

    var body: some View {
        GridRow {
            ForEach(week.days, id: \.date) { day in
                DayMark(day: day)
            }
            outcome
                .frame(width: Size.calendarDay, height: Size.calendarDay)
        }
    }

    @ViewBuilder private var outcome: some View {
        switch week.outcome {
        case .met:
            Image(systemName: "checkmark")
                .foregroundStyle(Palette.accent)
                .accessibilityLabel(Text("dashboard.calendar.met", bundle: .module))
        case .paused:
            Image(systemName: "pause")
                .foregroundStyle(Palette.secondaryText)
                .accessibilityLabel(Text("dashboard.calendar.paused", bundle: .module))
        case .missed, .inProgress:
            Color.clear
        }
    }
}

private struct DayMark: View {
    let day: StreakWeek.Day

    var body: some View {
        ZStack {
            if day.trained {
                Circle().fill(Palette.accent)
            } else if !day.isFuture {
                Circle().strokeBorder(Palette.secondaryText)
            }
        }
        .frame(width: Size.calendarDay, height: Size.calendarDay)
        .accessibilityLabel(label)
        .accessibilityHidden(day.isFuture)
    }

    private var label: Text {
        let date = day.date.formatted(date: .abbreviated, time: .omitted)
        return day.trained
            ? Text("dashboard.calendar.trained \(date)", bundle: .module)
            : Text("dashboard.calendar.rest \(date)", bundle: .module)
    }
}
