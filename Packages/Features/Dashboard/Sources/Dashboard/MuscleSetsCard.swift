import DesignSystem
import Domain
import SwiftUI

/// This week's working sets per muscle group, so an undertrained group stands out.
struct MuscleSetsCard: View {
    let tally: [MuscleSets]
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                Text("dashboard.muscles.title", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                Grid(alignment: .leading, horizontalSpacing: Spacing.medium, verticalSpacing: Spacing.medium) {
                    ForEach(tally, id: \.muscle) { row(for: $0) }
                }
            }
        }
        .accessibilityIdentifier("dashboard.muscles")
    }

    private func row(for entry: MuscleSets) -> some View {
        GridRow {
            entry.muscle.title
                .foregroundStyle(Palette.primaryText)
                .accessibilityValue(Text("dashboard.muscles.sets \(entry.sets)", bundle: .module))
            // At accessibility sizes the names need the width.
            if !typeSize.isAccessibilitySize {
                bar(share: Double(entry.sets) / Double(max(most, 1)))
            }
            Text(entry.sets, format: .number)
                .font(.setValue)
                .foregroundStyle(Palette.primaryText)
                .gridColumnAlignment(.trailing)
                .accessibilityHidden(true)
        }
    }

    private func bar(share: Double) -> some View {
        GeometryReader { proxy in
            Capsule()
                .fill(Palette.accent)
                .frame(width: max(proxy.size.width * share, Size.bar))
        }
        .frame(height: Size.bar)
        .accessibilityHidden(true)
    }

    private var most: Int { tally.map(\.sets).max() ?? 0 }
}
