import DesignSystem
import Domain
import OnboardingViewModels
import SwiftUI

/// The week filled from saved routines: what each day holds, why, and a way to change it.
struct AutofillWeek: View {
    let model: OnboardingModel
    let draft: AutofillDraft

    var body: some View {
        ForEach(draft.days) { day in
            AutofillDayCard(day: day, goal: model.planGoal, routines: draft.routines) { choice in
                withAnimation(Motion.smooth) { model.choose(choice, on: day.weekday) }
            } onSuggest: {
                withAnimation(Motion.smooth) { model.suggestWorkout(on: day.weekday) }
            }
        }
    }
}

private struct AutofillDayCard: View {
    let day: AutofillDraft.Day
    let goal: TrainingGoal?
    let routines: [Routine]
    let onChoose: (AutofillDraft.Choice) -> Void
    let onSuggest: () -> Void
    @Environment(\.calendar) private var calendar

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: weekdayName)
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)
                Spacer(minLength: Spacing.small)
                changeMenu
            }
            content
        }
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.surface, in: .rect(cornerRadius: Radius.large, style: .continuous))
    }

    @ViewBuilder private var content: some View {
        switch day.choice {
        case .matched(let routine, let fitsGoal):
            title(Text(verbatim: routine.name))
            detail(reason(fitsGoal: fitsGoal))
        case .picked(let routine):
            title(Text(verbatim: routine.name))
        case .suggested(let planned, _):
            title(Text(verbatim: planned.day.localizedName))
            detail(Text("onboarding.autofill.suggested", bundle: .module))
            ForEach(planned.exercises) { ExerciseLine(exercise: $0) }
        case .open:
            title(Text("onboarding.autofill.open \(weekdayName)", bundle: .module))
            suggestButton
                .buttonStyle(.bordered)
                .tint(Palette.accent)
        case .rest:
            title(Text("onboarding.autofill.rest", bundle: .module))
        }
    }

    private func title(_ text: Text) -> some View {
        text
            .font(.headline)
            .foregroundStyle(Palette.primaryText)
    }

    private func detail(_ text: Text) -> some View {
        text
            .font(.subheadline)
            .foregroundStyle(Palette.secondaryText)
    }

    private func reason(fitsGoal: Bool) -> Text {
        let kind = day.kind.localizedName
        guard fitsGoal, let goal else { return Text(verbatim: kind) }
        return switch goal {
        case .muscle: Text("onboarding.autofill.reason.muscle \(kind)", bundle: .module)
        case .strength: Text("onboarding.autofill.reason.strength \(kind)", bundle: .module)
        case .athletic: Text("onboarding.autofill.reason.athletic \(kind)", bundle: .module)
        case .general: Text("onboarding.autofill.reason.general \(kind)", bundle: .module)
        }
    }

    private var changeMenu: some View {
        Menu {
            ForEach(routines) { routine in
                Button {
                    onChoose(.picked(routine))
                } label: {
                    Text(verbatim: routine.name)
                }
            }
            Divider()
            suggestButton
            Button {
                onChoose(.rest)
            } label: {
                Text("onboarding.autofill.rest", bundle: .module)
            }
        } label: {
            Text("onboarding.autofill.change", bundle: .module)
                .font(.subheadline)
                .frame(minWidth: Size.minimumTapTarget, minHeight: Size.minimumTapTarget)
        }
        .tint(Palette.accent)
        .accessibilityLabel(Text("onboarding.autofill.change.label \(weekdayName)", bundle: .module))
    }

    private var suggestButton: some View {
        Button(action: onSuggest) {
            Text("onboarding.autofill.suggest", bundle: .module)
        }
    }

    private var weekdayName: String {
        calendar.standaloneWeekdaySymbols[day.weekday.rawValue - 1]
    }
}
