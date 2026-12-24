import DesignSystem
import Domain
import SwiftUI

/// The routine due next and when, with a one-tap start, or a pointer to create the first routine.
///
/// It's the screen's panel while there is a workout to do now, and a plain card otherwise.
struct NextRoutineCard: View {
    let next: NextRoutine?
    let daysUntil: Int?
    let place: GymProfile?
    let onStart: (Routine) -> Void
    let onSwitchPlace: (Routine) -> Void

    /// A routine without a day counts, since any day is right for it.
    private var isReady: Bool { next != nil && (daysUntil ?? 0) <= 0 }

    var body: some View {
        Card(isPanel: isReady) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                when
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(supportingText)
                if let next {
                    suggestion(next.routine)
                } else {
                    Text("dashboard.next.empty", bundle: .module)
                        .foregroundStyle(Palette.primaryText)
                        .accessibilityIdentifier("dashboard.next.empty")
                }
            }
        }
    }

    private var supportingText: Color { isReady ? Palette.panelSecondaryText : Palette.secondaryText }

    private var when: Text {
        switch (daysUntil, next?.day) {
        case (0, _): Text("dashboard.next.today", bundle: .module)
        case (1, _): Text("dashboard.next.tomorrow", bundle: .module)
        case (_, let day?): Text(day, format: .dateTime.weekday(.wide))
        case (_, nil): Text("dashboard.next.title", bundle: .module)
        }
    }

    @ViewBuilder private func suggestion(_ routine: Routine) -> some View {
        Text(routine.name)
            .font(.panelTitle)
            .foregroundStyle(isReady ? Palette.panelText : Palette.primaryText)
        Text("dashboard.next.exercises \(routine.exercises.count)", bundle: .module)
            .font(.subheadline)
            .foregroundStyle(supportingText)
        if let place { placeButton(place, for: routine) }
        Button {
            onStart(routine)
        } label: {
            Text("dashboard.next.start", bundle: .module)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.capsule(isReady ? .panelPrimary : .secondary))
        .padding(.top, Spacing.medium)
        .accessibilityLabel(Text("dashboard.next.start.label \(routine.name)", bundle: .module))
        .accessibilityIdentifier("dashboard.next.start")
    }

    private func placeButton(_ place: GymProfile, for routine: Routine) -> some View {
        Button {
            onSwitchPlace(routine)
        } label: {
            Label {
                Text(verbatim: place.name)
            } icon: {
                Image(systemName: "mappin.and.ellipse")
            }
            .font(.subheadline.weight(.medium))
            .frame(minHeight: Size.minimumTapTarget)
            .contentShape(.rect)
        }
        .tint(isReady ? Palette.panelText : Palette.accent)
        .accessibilityHint(Text("dashboard.next.place.hint", bundle: .module))
        .accessibilityIdentifier("dashboard.next.place")
    }
}
