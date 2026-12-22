import DesignSystem
import Domain
import SwiftUI

/// The routine due next and when, with a one-tap start, or a pointer to create the first routine.
struct NextRoutineCard: View {
    let next: NextRoutine?
    let daysUntil: Int?
    let onStart: (Routine) -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.small) {
                when
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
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

    private var when: Text {
        switch (daysUntil, next?.day) {
        case (0, _): Text("dashboard.next.today", bundle: .module)
        case (1, _): Text("dashboard.next.tomorrow", bundle: .module)
        case (_, let day?): Text(day, format: .dateTime.weekday(.wide))
        case (_, nil): Text("dashboard.next.title", bundle: .module)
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
            .tint(Palette.accentFill)
            .accessibilityLabel(Text("dashboard.next.start.label \(routine.name)", bundle: .module))
            .accessibilityIdentifier("dashboard.next.start")
        }
    }
}
