import SwiftUI

/// One toggle per day, in the order the person's calendar starts its week.
///
/// Days are calendar weekday numbers, 1 for Sunday, as `Calendar` counts them, so this works
/// for any screen that picks training days.
public struct WeekdayPicker: View {
    private let selection: Set<Int>
    private let identifier: String
    private let onToggle: (Int) -> Void
    @Environment(\.calendar) private var calendar
    // Scales with Dynamic Type so the day letter never clips inside its circle.
    @ScaledMetric(relativeTo: .subheadline) private var circleSize = Size.dayMarker

    /// A picker showing `selection`; each button's accessibility identifier is `identifier.<day>`.
    public init(selection: Set<Int>, identifier: String, onToggle: @escaping (Int) -> Void) {
        self.selection = selection
        self.identifier = identifier
        self.onToggle = onToggle
    }

    /// The seven day buttons.
    public var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            ForEach(days, id: \.self) { day in
                dayButton(day)
            }
        }
    }

    private var days: [Int] {
        let all = Array(1...calendar.weekdaySymbols.count)
        let first = all.firstIndex(of: calendar.firstWeekday) ?? all.startIndex
        return Array(all[first...] + all[..<first])
    }

    private func dayButton(_ day: Int) -> some View {
        let isOn = selection.contains(day)
        let index = day - 1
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
        .accessibilityIdentifier("\(identifier).\(day)")
    }
}
