import DesignSystem
import Domain
import SwiftUI

/// Offers more weight on a lift that reached the top of its rep range last time, with a
/// choice of steps for gyms without the smallest plates.
struct IncreaseOfferRow: View {
    let increase: WeightIncrease
    let unit: WeightUnit
    let onApply: (Weight) -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            header
            Text(
                "log.increase.detail \(increase.current.value(in: unit), format: WeightText.format) \(symbol)",
                bundle: .module
            )
            .font(.footnote)
            .foregroundStyle(Palette.secondaryText)
            HStack(spacing: Spacing.small) {
                ForEach(increase.steps, id: \.self) { step in
                    stepButton(step)
                }
            }
        }
        .padding(.vertical, Spacing.xSmall)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Label {
                Text("log.increase.title", bundle: .module)
            } icon: {
                Image(systemName: "arrow.up.circle.fill")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.accent)
            Spacer(minLength: Spacing.small)
            dismissButton
        }
    }

    private var symbol: Text {
        Text(unit.symbolKey, bundle: .module)
    }

    private var dismissButton: some View {
        Button(action: onDismiss) {
            Image(systemName: "xmark")
                .font(.footnote.weight(.semibold))
                .frame(minWidth: Size.minimumTapTarget, minHeight: Size.minimumTapTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Palette.secondaryText)
        .accessibilityLabel(Text("log.increase.dismiss", bundle: .module))
        .accessibilityIdentifier("log.increase.dismiss")
    }

    @ViewBuilder private func stepButton(_ step: Weight) -> some View {
        if step == increase.suggested {
            Button {
                onApply(step)
            } label: {
                stepLabel(step)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accent)
            .accessibilityIdentifier("log.increase.apply")
        } else {
            Button {
                onApply(step)
            } label: {
                stepLabel(step)
            }
            .buttonStyle(.bordered)
            .tint(Palette.accent)
        }
    }

    private func stepLabel(_ step: Weight) -> some View {
        let amount = step.value(in: unit)
        return Text("log.increase.step \(amount, format: WeightText.format) \(symbol)", bundle: .module)
            .font(.subheadline.weight(.semibold).monospacedDigit())
            .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
    }
}
