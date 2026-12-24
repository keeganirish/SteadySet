import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// My Week with a friend's workouts filled in, to change day by day and then save.
struct ArrangeWeekView: View {
    let model: ReceivedWorkoutsModel
    @State private var arrangement: WeekArrangement
    @State private var changingDay: Weekday?
    @Environment(\.calendar) private var calendar

    /// Starts from `suggestion` for `model`'s workouts.
    init(model: ReceivedWorkoutsModel, suggestion: WeekArrangement) {
        self.model = model
        _arrangement = State(initialValue: suggestion)
    }

    var body: some View {
        List {
            Group {
                if let alternative = arrangement.alternative {
                    Toggle(isOn: $arrangement.usesAlternative.animation(Motion.smooth)) {
                        title(of: alternative)
                    }
                    .accessibilityIdentifier("arrange.alternative")
                }
                Section {
                    ForEach(Weekday.mondayFirst) { row(for: $0) }
                } header: {
                    Text("week.title", bundle: .module)
                } footer: {
                    footer
                }
            }
            .listRowBackground(Palette.surface)
        }
        .screenBackground()
        .navigationTitle(Text("arrange.title", bundle: .module))
        .toolbar { saveButton }
        .sheet(item: $changingDay) { dayPicker(for: $0) }
    }

    private var saveButton: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button {
                Task { await model.save(arrangement) }
            } label: {
                Text("common.save", bundle: .module)
            }
            .disabled(!arrangement.hasChanges)
            .accessibilityIdentifier("arrange.save")
        }
    }

    private var footer: some View {
        let (before, after) = arrangement.dayCounts
        return VStack(alignment: .leading, spacing: Spacing.xSmall) {
            if before == after {
                Text("arrange.days \(after)", bundle: .module)
            } else {
                Text("arrange.days.changed \(after) \(before)", bundle: .module)
            }
            Text("arrange.footer", bundle: .module)
        }
    }

    private func title(of alternative: WeekArrangement.Alternative) -> Text {
        switch alternative {
        case .keepDayCount(let count): Text("arrange.keepDayCount \(count)", bundle: .module)
        case .keepOtherDays: Text("arrange.keepOtherDays", bundle: .module)
        }
    }

    private func row(for weekday: Weekday) -> some View {
        Button {
            changingDay = weekday
        } label: {
            LabeledContent {
                VStack(alignment: .trailing, spacing: Spacing.xxSmall) {
                    name(of: model.routine(arrangement.days[weekday]))
                        .fontWeight(.semibold)
                        .foregroundStyle(Palette.primaryText)
                    if arrangement.changes(weekday) {
                        previousName(on: weekday)
                            .font(.subheadline)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
            } label: {
                Text(verbatim: weekday.name(in: calendar))
                    .foregroundStyle(arrangement.changes(weekday) ? Palette.accent : Palette.primaryText)
            }
            .frame(minHeight: Size.minimumTapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("week.day.hint", bundle: .module))
        .accessibilityIdentifier("arrange.day.\(weekday.rawValue)")
    }

    private func name(of routine: Routine?) -> Text {
        routine.map { Text(verbatim: $0.name) } ?? Text("week.rest", bundle: .module)
    }

    private func previousName(on weekday: Weekday) -> Text {
        model.week[weekday].map { Text("arrange.was \($0.name)", bundle: .module) }
            ?? Text("arrange.wasRest", bundle: .module)
    }

    private func dayPicker(for weekday: Weekday) -> some View {
        DayPickerView(
            dayName: weekday.name(in: calendar),
            received: model.workouts?.routines.map(\.routine) ?? [],
            choices: model.ownChoices(for: weekday),
            current: arrangement.days[weekday]
        ) { routineID in
            arrangement.set(routineID, on: weekday)
        }
    }
}
