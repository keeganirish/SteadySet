import DesignSystem
import Domain
import SwiftUI

/// The streak in weeks, this week's progress on the ring, and the weekly goal.
struct StreakCard: View {
    let streak: StreakSummary
    @Binding var weeklyTarget: Int

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                HStack(spacing: Spacing.large) {
                    ring
                    VStack(alignment: .leading, spacing: Spacing.xSmall) {
                        Text("dashboard.streak.caption", bundle: .module)
                            .font(.subheadline)
                            .foregroundStyle(Palette.secondaryText)
                        Text("dashboard.streak.weeks \(streak.weeks)", bundle: .module)
                            .font(.statValue)
                            .foregroundStyle(Palette.primaryText)
                            .contentTransition(.numericText())
                    }
                }
                .accessibilityElement(children: .combine)
                Stepper(value: $weeklyTarget, in: UserProfile.weeklyTargetRange) {
                    Text("dashboard.goal \(weeklyTarget)", bundle: .module)
                        .foregroundStyle(Palette.primaryText)
                }
                .accessibilityIdentifier("dashboard.goal")
            }
        }
    }

    private var ring: some View {
        let target = max(streak.targetThisWeek, 1)
        return ZStack {
            ProgressRing(progress: Double(streak.daysThisWeek) / Double(target))
            Text("dashboard.week.fraction \(streak.daysThisWeek) \(streak.targetThisWeek)", bundle: .module)
                .font(.setValue)
                .foregroundStyle(Palette.primaryText)
                .accessibilityLabel(
                    Text("dashboard.week.progress \(streak.daysThisWeek) \(streak.targetThisWeek)", bundle: .module)
                )
        }
        .frame(width: Size.streakRing, height: Size.streakRing)
    }
}
