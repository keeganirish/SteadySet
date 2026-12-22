import DesignSystem
import Domain
import SwiftUI

/// Offers a routine whose day passed without a workout. Either answer leaves the schedule as it is.
struct MissedCard: View {
    let routine: Routine
    let day: Date
    let onStart: (Routine) -> Void
    let onDismiss: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text("dashboard.missed.title \(day.formatted(.dateTime.weekday(.wide)))", bundle: .module)
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                    Text(routine.name)
                        .font(.title3.bold())
                        .foregroundStyle(Palette.primaryText)
                }
                .accessibilityElement(children: .combine)
                actions
            }
        }
    }

    private var actions: some View {
        HStack(spacing: Spacing.medium) {
            Button {
                onStart(routine)
            } label: {
                Text("dashboard.missed.today", bundle: .module)
                    .bold()
                    .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accentFill)
            .accessibilityIdentifier("dashboard.missed.today")
            Button(action: onDismiss) {
                Text("dashboard.missed.dismiss", bundle: .module)
                    .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
            }
            .buttonStyle(.bordered)
            .tint(Palette.secondaryText)
            .accessibilityIdentifier("dashboard.missed.dismiss")
        }
    }
}
