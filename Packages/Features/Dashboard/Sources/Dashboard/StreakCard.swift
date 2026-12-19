import DesignSystem
import SwiftUI

/// The daily streak, with this week's finished workout days on the ring.
struct StreakCard: View {
    let streak: Int
    let progress: (done: Int, planned: Int)
    @ScaledMetric(relativeTo: .title) private var ringSize = Size.streakRing

    var body: some View {
        Card {
            HStack(spacing: Spacing.large) {
                ring
                VStack(alignment: .leading, spacing: Spacing.xSmall) {
                    Text("dashboard.streak.caption", bundle: .module)
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                    Text("dashboard.streak.days \(streak)", bundle: .module)
                        .font(.statValue)
                        .foregroundStyle(Palette.primaryText)
                        .contentTransition(.numericText(value: Double(streak)))
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var ring: some View {
        ZStack {
            ProgressRing(progress: Double(progress.done) / Double(max(progress.planned, 1)))
            Text("dashboard.week.fraction \(progress.done) \(progress.planned)", bundle: .module)
                .font(.setValue)
                .foregroundStyle(Palette.primaryText)
                .minimumScaleFactor(Self.fractionMinimumScale)
                .accessibilityLabel(
                    Text("dashboard.week.progress \(progress.done) \(progress.planned)", bundle: .module)
                )
        }
        .frame(width: ringSize, height: ringSize)
    }

    // Two-digit fractions still fit inside the ring at the largest text sizes.
    private static let fractionMinimumScale = 0.6
}
