import DesignSystem
import SwiftUI

/// A large tappable answer with a one-line description, highlighted when chosen.
struct OptionCard: View {
    let title: LocalizedStringKey
    var detail: LocalizedStringKey?
    let isSelected: Bool
    let identifier: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            label
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    private var label: some View {
        HStack(spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(title, bundle: .module)
                    .font(.headline)
                    .foregroundStyle(Palette.primaryText)
                if let detail {
                    Text(detail, bundle: .module)
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            Spacer(minLength: Spacing.small)
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isSelected ? Palette.accent : Palette.secondaryText)
                .accessibilityHidden(true)
        }
        .padding(Spacing.large)
        .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget, alignment: .leading)
        .background(Palette.surface, in: .rect(cornerRadius: Radius.large, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
                .strokeBorder(isSelected ? Palette.accent : .clear, lineWidth: Size.ringStroke)
        }
        .contentShape(.rect(cornerRadius: Radius.large, style: .continuous))
        .animation(Motion.snappy, value: isSelected)
    }
}
