import DesignSystem
import LoggingViewModels
import SwiftUI

/// The rest countdown pinned above the bottom edge, with ±15 s and skip.
struct RestTimerBar: View {
    private static let longerKey: LocalizedStringKey = "rest.longer"
    private static let shorterKey: LocalizedStringKey = "rest.shorter"
    private static let longerLabelKey: LocalizedStringKey = "rest.longer.label"
    private static let shorterLabelKey: LocalizedStringKey = "rest.shorter.label"

    // The countdown shrinks on narrow iPhones and at large text sizes; wrapping makes it unreadable.
    private static let countdownMinimumScale = 0.6

    let timer: RestTimerModel
    let endsAt: Date

    var body: some View {
        HStack(spacing: Spacing.small) {
            TimelineView(.animation(minimumInterval: 1)) { context in
                countdown(remaining: max(0, endsAt.timeIntervalSince(context.date)))
            }
            Spacer(minLength: Spacing.small)
            adjustButton(longer: false)
            adjustButton(longer: true)
            Button {
                timer.skip()
            } label: {
                Text("rest.skip", bundle: .module)
                    .bold()
                    .frame(minHeight: Size.minimumTapTarget)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accent)
            .accessibilityIdentifier("rest.skip")
        }
        .padding(.horizontal, Spacing.large)
        .padding(.vertical, Spacing.small)
        .background(.regularMaterial, in: .rect(cornerRadius: Radius.large, style: .continuous))
        .padding(.horizontal, Spacing.large)
        .padding(.bottom, Spacing.small)
    }

    private func countdown(remaining: TimeInterval) -> some View {
        let total = timer.total / .seconds(1)
        let progress = total > 0 ? remaining / total : 0
        return HStack(spacing: Spacing.small) {
            ProgressRing(progress: progress)
                .frame(width: Size.minimumTapTarget, height: Size.minimumTapTarget)
            Text(Duration.seconds(remaining.rounded(.up)).formatted(.time(pattern: .minuteSecond)))
                .font(.timer)
                .foregroundStyle(Palette.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(Self.countdownMinimumScale)
                .contentTransition(.numericText(countsDown: true))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("rest.label", bundle: .module))
    }

    private func adjustButton(longer: Bool) -> some View {
        Button {
            timer.adjust(longer: longer)
        } label: {
            Text(longer ? Self.longerKey : Self.shorterKey, bundle: .module)
                .font(.setValue)
                .frame(minHeight: Size.minimumTapTarget)
        }
        .buttonStyle(.bordered)
        .tint(Palette.accent)
        .accessibilityLabel(Text(longer ? Self.longerLabelKey : Self.shorterLabelKey, bundle: .module))
    }
}
