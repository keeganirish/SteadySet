import DesignSystem
import Domain
import SwiftUI

/// This week's working sets per muscle group, so an undertrained group stands out.
struct MuscleSetsCard: View {
    let tally: [MuscleSets]

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                Text("dashboard.muscles.title", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                ForEach(tally, id: \.muscle) { entry in
                    HStack {
                        entry.muscle.title
                            .foregroundStyle(Palette.primaryText)
                        Spacer()
                        Text("dashboard.muscles.sets \(entry.sets)", bundle: .module)
                            .font(.setHint)
                            .foregroundStyle(Palette.secondaryText)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .accessibilityIdentifier("dashboard.muscles")
    }
}
