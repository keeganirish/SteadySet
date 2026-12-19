import DashboardViewModels
import DesignSystem
import Domain
import SwiftUI

/// The latest body weight, opening the full log.
struct BodyWeightCard: View {
    let model: BodyWeightModel
    let onOpen: () -> Void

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
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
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

    private var symbol: Text {
        Text(model.unit.symbolKey, bundle: .module)
    }
}
