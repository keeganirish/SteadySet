import DesignSystem
import Domain
import SwiftUI

/// The routine to do next with a one-tap start, or a pointer to create the first routine.
struct NextWorkoutCard: View {
    let routine: Routine?
    let onStart: (Routine) -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text("dashboard.next.title", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                if let routine {
                    suggestion(routine)
                } else {
                    Text("dashboard.next.empty", bundle: .module)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
        }
    }

    private func suggestion(_ routine: Routine) -> some View {
        HStack {
            Text(routine.name)
                .font(.title3.bold())
                .foregroundStyle(Palette.primaryText)
            Spacer(minLength: Spacing.small)
            Button {
                onStart(routine)
            } label: {
                Text("dashboard.next.start", bundle: .module)
                    .bold()
                    .frame(minHeight: Size.minimumTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accent)
            .accessibilityLabel(Text("dashboard.next.start.label \(routine.name)", bundle: .module))
            .accessibilityIdentifier("dashboard.next.start")
        }
    }
}
