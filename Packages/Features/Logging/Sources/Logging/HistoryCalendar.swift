import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// A month of history with each workout day marked. Picking a day narrows the list to it.
struct HistoryCalendar: View {
    @Bindable private var model: HistoryModel
    @Environment(\.calendar) private var calendar
    @State private var shownMonth: Date?

    init(model: HistoryModel) {
        self.model = model
    }

    var body: some View {
        if let grid = MonthGrid(
            containing: shownMonth ?? model.now,
            calendar: calendar,
            workoutDates: model.workoutDates
        ) {
            VStack(spacing: Spacing.small) {
                header(for: grid.month)
                Grid(horizontalSpacing: 0, verticalSpacing: Spacing.xSmall) {
                    weekdayRow
                    ForEach(grid.weeks.indices, id: \.self) { row in
                        GridRow {
                            ForEach(grid.weeks[row].indices, id: \.self) { column in
                                cell(for: grid.weeks[row][column])
                            }
                        }
                    }
                }
            }
            .accessibilityIdentifier("history.calendar")
        }
    }

    private var weekdayRow: some View {
        let initials = MonthGrid.weekdayInitials(in: calendar)
        return GridRow {
            ForEach(initials.indices, id: \.self) { index in
                Text(verbatim: initials[index])
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
        }
    }

    private func header(for month: DateInterval) -> some View {
        HStack {
            monthButton(from: month.start, by: -1, icon: "chevron.left", label: "history.calendar.previous")
            Spacer()
            Text(month.start, format: .dateTime.month(.wide).year())
                .font(.headline)
                .foregroundStyle(Palette.primaryText)
            Spacer()
            monthButton(from: month.start, by: 1, icon: "chevron.right", label: "history.calendar.next")
                .disabled(month.end > model.now)
        }
    }

    private func monthButton(from start: Date, by months: Int, icon: String, label: LocalizedStringKey) -> some View {
        Button {
            shownMonth = calendar.date(byAdding: .month, value: months, to: start)
        } label: {
            Label {
                Text(label, bundle: .module)
            } icon: {
                Image(systemName: icon)
            }
            .labelStyle(.iconOnly)
            .frame(minWidth: Size.minimumTapTarget, minHeight: Size.minimumTapTarget)
        }
        .buttonStyle(.borderless)
        .tint(Palette.accent)
    }

    @ViewBuilder private func cell(for day: MonthGrid.Day?) -> some View {
        if let day {
            let isSelected = model.selectedDay?.start == day.start
            Button {
                model.selectedDay = isSelected ? nil : calendar.dateInterval(of: .day, for: day.start)
            } label: {
                DayCell(day: day, isSelected: isSelected)
            }
            .buttonStyle(.borderless)
            .disabled(!day.hasWorkout)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        } else {
            Color.clear.frame(maxWidth: .infinity)
        }
    }
}

private struct DayCell: View {
    let day: MonthGrid.Day
    let isSelected: Bool

    var body: some View {
        Text(day.start, format: .dateTime.day())
            .font(.subheadline.monospacedDigit().weight(day.hasWorkout ? .bold : .regular))
            .foregroundStyle(text)
            .frame(width: Size.minimumTapTarget, height: Size.minimumTapTarget)
            .background {
                if day.hasWorkout {
                    Circle()
                        .fill(isSelected ? Palette.accentFill : Palette.completedSurface)
                        .padding(Spacing.xxSmall)
                }
            }
            .animation(Motion.snappy, value: isSelected)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(day.start, format: .dateTime.weekday(.wide).month(.wide).day()))
            .accessibilityValue(
                day.hasWorkout
                    ? Text("history.calendar.workout", bundle: .module)
                    : Text("history.calendar.none", bundle: .module)
            )
    }

    private var text: Color {
        if isSelected { return Palette.panelText }
        return day.hasWorkout ? Palette.accent : Palette.secondaryText
    }
}
