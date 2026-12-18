import DesignSystem
import Domain
import SwiftUI

/// The routine to do next with a one-tap start, or a pointer to create the first routine.
struct NextWorkoutCard: View {
    let next: NextRoutine?
    let daysUntil: Int?
    let onStart: (Routine) -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text("dashboard.next.title", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                if let next {
                    suggestion(next)
                } else {
                    Text("dashboard.next.empty", bundle: .module)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
        }
    }

    private func suggestion(_ next: NextRoutine) -> some View {
        HStack {
            heading(next)
            Spacer(minLength: Spacing.small)
            Button {
                onStart(next.routine)
            } label: {
                Text("dashboard.next.start", bundle: .module)
                    .bold()
                    .frame(minHeight: Size.minimumTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accent)
            .accessibilityLabel(Text("dashboard.next.start.label \(next.routine.name)", bundle: .module))
            .accessibilityIdentifier("dashboard.next.start")
        }
    }

    private func heading(_ next: NextRoutine) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(next.routine.name)
                .font(.title3.bold())
                .foregroundStyle(Palette.primaryText)
            if let day = next.day, let daysUntil {
                when(day, daysUntil: daysUntil)
                    .font(.subheadline)
                    .foregroundStyle(Palette.accent)
            }
        }
    }

    private func when(_ day: Date, daysUntil: Int) -> Text {
        switch daysUntil {
        case 0: Text("dashboard.next.today", bundle: .module)
        case 1: Text("dashboard.next.tomorrow", bundle: .module)
        default: Text(day, format: .dateTime.weekday(.wide))
        }
    }
}
