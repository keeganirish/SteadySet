import DashboardViewModels
import DesignSystem
import Domain
import SwiftUI

/// The latest body weight, opening the full log.
struct BodyWeightCard: View {
    let model: BodyWeightModel
    let onOpen: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: onOpen) {
            Card {
                HStack {
                    VStack(alignment: .leading, spacing: Spacing.xSmall) {
                        Text("dashboard.weight.title", bundle: .module)
                            .font(.subheadline)
                            .foregroundStyle(Palette.secondaryText)
                        latest
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(Palette.secondaryText)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("dashboard.weight")
    }

    @ViewBuilder private var latest: some View {
        if let entry = model.entries.first {
            latestLayout {
                Text("dashboard.weight.value \(entry.value, format: WeightText.format) \(symbol)", bundle: .module)
                    .font(.statValue)
                    .foregroundStyle(Palette.primaryText)
                Text(entry.date, format: .dateTime.month(.abbreviated).day())
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        } else {
            Text("dashboard.weight.empty", bundle: .module)
                .foregroundStyle(Palette.primaryText)
        }
    }

    /// The date goes below the weight at accessibility sizes, where the two don't fit on a line.
    private var latestLayout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xSmall))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: Spacing.xSmall))
    }

    private var symbol: Text {
        Text(model.unit.symbolKey, bundle: .module)
    }
}
