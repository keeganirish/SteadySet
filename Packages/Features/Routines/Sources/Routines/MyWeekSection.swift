import DesignSystem
import Domain
import SwiftUI

/// The seven days of My Week, each a button that opens its choices, with where it is trained once
/// there is more than one place.
struct MyWeekSection: View {
    let week: WeekPlan
    /// The date the row for a weekday stands for.
    let date: (Weekday) -> Date
    let onChange: (Weekday) -> Void
    let onSwitchPlace: (Routine, Date) -> Void
    let onAutofill: () -> Void
    @Environment(\.calendar) private var calendar

    var body: some View {
        Section {
            ForEach(Weekday.ordered(in: calendar)) { weekday in
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    row(for: weekday)
                    placeButton(for: weekday)
                }
            }
        } header: {
            header
        } footer: {
            Text("week.footer", bundle: .module)
        }
    }

    // In the header rather than a row of its own, so the routines below stay within reach.
    private var header: some View {
        HStack {
            Text("week.title", bundle: .module)
            Spacer(minLength: Spacing.small)
            Button(action: onAutofill) {
                Text("week.autofill", bundle: .module)
                    .font(.subheadline)
                    .frame(minHeight: Size.minimumTapTarget)
            }
            .textCase(nil)
            .tint(Palette.accent)
            .accessibilityLabel(Text("week.autofill.label", bundle: .module))
            .accessibilityHint(Text("week.autofill.hint", bundle: .module))
            .accessibilityIdentifier("week.autofill")
        }
    }

    private func row(for weekday: Weekday) -> some View {
        Button {
            onChange(weekday)
        } label: {
            LabeledContent {
                HStack(spacing: Spacing.small) {
                    routineName(week[weekday])
                    Image(systemName: "chevron.up.chevron.down")
                        .imageScale(.small)
                        .foregroundStyle(Palette.secondaryText)
                        .accessibilityHidden(true)
                }
            } label: {
                Text(verbatim: weekday.name(in: calendar))
                    .foregroundStyle(Palette.primaryText)
            }
            .frame(minHeight: Size.minimumTapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("week.day.hint", bundle: .module))
        .accessibilityIdentifier("week.day.\(weekday.rawValue)")
    }

    @ViewBuilder private func placeButton(for weekday: Weekday) -> some View {
        let date = date(weekday)
        if let routine = week[weekday], let place = week.place(on: date, calendar: calendar) {
            Button {
                onSwitchPlace(routine, date)
            } label: {
                Label {
                    Text(verbatim: place.name)
                } icon: {
                    Image(systemName: "mappin.and.ellipse")
                }
                .font(.subheadline)
                .frame(minHeight: Size.minimumTapTarget)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Palette.accent)
            .accessibilityLabel(Text("week.place \(weekday.name(in: calendar)) \(place.name)", bundle: .module))
            .accessibilityHint(Text("week.place.hint", bundle: .module))
            .accessibilityIdentifier("week.place.\(weekday.rawValue)")
        }
    }

    @ViewBuilder private func routineName(_ routine: Routine?) -> some View {
        if let routine {
            Text(verbatim: routine.name)
                .fontWeight(.semibold)
                .foregroundStyle(Palette.primaryText)
        } else {
            Text("week.rest", bundle: .module)
                .foregroundStyle(Palette.secondaryText)
        }
    }
}
