import DesignSystem
import Domain
import SwiftUI

/// One toggle per day, in the order the person's calendar starts its week.
struct WeekdayPicker: View {
    let selection: Set<Weekday>
    let onToggle: (Weekday) -> Void
    @Environment(\.calendar) private var calendar
    // Scales with Dynamic Type so the day letter never clips inside its circle.
    @ScaledMetric(relativeTo: .subheadline) private var circleSize = Size.calendarDay

    var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            ForEach(days, id: \.self) { day in
                dayButton(day)
            }
        }
    }

    private var days: [Weekday] {
        let all = Weekday.allCases
        let first = all.firstIndex { $0.rawValue == calendar.firstWeekday } ?? all.startIndex
        return Array(all[first...] + all[..<first])
    }

    private func dayButton(_ day: Weekday) -> some View {
        let isOn = selection.contains(day)
        let index = day.rawValue - 1
        return Button {
            onToggle(day)
        } label: {
            Text(verbatim: calendar.veryShortStandaloneWeekdaySymbols[index])
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isOn ? Palette.surface : Palette.primaryText)
                .frame(width: circleSize, height: circleSize)
                .background(Circle().fill(isOn ? Palette.accent : Palette.background))
                .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
                .contentShape(Rectangle())
                .animation(Motion.snappy, value: isOn)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isOn)
        .accessibilityLabel(Text(verbatim: calendar.standaloneWeekdaySymbols[index]))
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("routineEditor.day.\(day.rawValue)")
    }
}
