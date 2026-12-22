import DesignSystem
import LoggingViewModels
import SwiftUI

/// The rest countdown pinned above the bottom edge, with ±15 s and skip.
struct RestTimerBar: View {
    private static let longerKey: LocalizedStringKey = "rest.longer"
    private static let shorterKey: LocalizedStringKey = "rest.shorter"
    private static let longerLabelKey: LocalizedStringKey = "rest.longer.label"
    private static let shorterLabelKey: LocalizedStringKey = "rest.shorter.label"

    // Text in the bar shrinks on narrow iPhones and at large text sizes; wrapping makes it unreadable.
    private static let minimumScale = 0.6
    // Three buttons share one row; above this size their labels no longer fit, even shrunk.
    private static let largestButtonText = DynamicTypeSize.accessibility2

    let timer: RestTimerModel
    let endsAt: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Side by side, or the countdown above the buttons at accessibility text sizes.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Spacing.small))
            : AnyLayout(HStackLayout(spacing: Spacing.small))
    }

    /// Buttons share the row equally at accessibility sizes, so no single label is cut short.
    private var buttonWidth: CGFloat? {
        typeSize.isAccessibilitySize ? .infinity : nil
    }

    var body: some View {
        layout {
            TimelineView(.animation(minimumInterval: 1)) { context in
                countdown(remaining: max(0, endsAt.timeIntervalSince(context.date)))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: Spacing.small) {
                adjustButton(longer: false)
                adjustButton(longer: true)
                skipButton
            }
            .dynamicTypeSize(...Self.largestButtonText)
            // The buttons take the width they need first; the countdown fits in the rest.
            .layoutPriority(1)
        }
        .lineLimit(1)
        .minimumScaleFactor(Self.minimumScale)
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.small)
        .background(.regularMaterial, in: .rect(cornerRadius: Radius.large, style: .continuous))
        .padding(.horizontal, Spacing.large)
        .padding(.bottom, Spacing.small)
    }

    private var skipButton: some View {
        Button {
            timer.skip()
        } label: {
            Text("rest.skip", bundle: .module)
                .bold()
                .frame(maxWidth: buttonWidth, minHeight: Size.minimumTapTarget)
        }
        .buttonStyle(.borderedProminent)
        .tint(Palette.accentFill)
        .accessibilityIdentifier("rest.skip")
    }

    private func countdown(remaining: TimeInterval) -> some View {
        let total = timer.total / .seconds(1)
        let progress = total > 0 ? remaining / total : 0
        let left = Duration.seconds(remaining.rounded(.up))
        return HStack(spacing: Spacing.small) {
            ProgressRing(progress: progress)
                .frame(width: Size.minimumTapTarget, height: Size.minimumTapTarget)
            Text(left.formatted(.time(pattern: .minuteSecond)))
                .font(.timer)
                .foregroundStyle(Palette.primaryText)
                .contentTransition(.numericText(countsDown: true))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("rest.label", bundle: .module))
        .accessibilityValue(Text(left, format: .units(allowed: [.minutes, .seconds], width: .wide)))
        .accessibilityAddTraits(.updatesFrequently)
    }

    private func adjustButton(longer: Bool) -> some View {
        Button {
            timer.adjust(longer: longer)
        } label: {
            Text(longer ? Self.longerKey : Self.shorterKey, bundle: .module)
                .font(.setValue)
                .frame(maxWidth: buttonWidth, minHeight: Size.minimumTapTarget)
        }
        .buttonStyle(.bordered)
        .tint(Palette.accent)
        .accessibilityLabel(Text(longer ? Self.longerLabelKey : Self.shorterLabelKey, bundle: .module))
    }
}
