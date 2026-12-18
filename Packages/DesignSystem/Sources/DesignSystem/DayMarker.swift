import SwiftUI

/// One day of a week row. Each kind has its own shape, so the row reads without colour.
public struct DayMarker: View {
    /// What the day came to.
    public enum Kind: Sendable {
        /// A workout was finished: a filled circle.
        case done
        /// A workout is due today: a thick accent ring.
        case due
        /// A workout day still to come: a thin ring.
        case planned
        /// A workout day that passed without one: a cross.
        case missed
        /// A rest day: a small dot.
        case rest
    }

    private let kind: Kind

    /// A marker for `kind`, filling the frame it's given.
    public init(_ kind: Kind) {
        self.kind = kind
    }

    /// The marker's shape.
    public var body: some View {
        switch kind {
        case .done:
            Circle().fill(Palette.accent)
        case .due:
            Circle().strokeBorder(Palette.accent, lineWidth: Size.ringStroke)
        case .planned:
            Circle().strokeBorder(Palette.secondaryText)
        case .missed:
            Image(systemName: "xmark")
                .font(.caption2.bold())
                .foregroundStyle(Palette.secondaryText)
                .accessibilityHidden(true)
        case .rest:
            Circle()
                .fill(Palette.secondaryText)
                .frame(width: Spacing.xSmall, height: Spacing.xSmall)
        }
    }
}
