import DesignSystem
import Domain
import SwiftUI

/// This week on the app's ring, a segment per day, with the daily streak in the middle.
struct StreakCard: View {
    let streak: Int
    let week: [(day: Date, status: PlanDay)]
    let progress: (done: Int, planned: Int)
    @ScaledMetric(relativeTo: .title) private var scaledRing = Size.summaryRing
    @ScaledMetric(relativeTo: .title) private var stroke = Size.weekRingStroke
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            layout {
                ring
                    .frame(width: ringSize, height: ringSize)
                caption
            }
        }
    }

    private var ringSize: CGFloat { min(scaledRing, Size.largestRing) }

    /// The caption goes below the ring at accessibility sizes, where it needs the whole width.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.large))
            : AnyLayout(HStackLayout(spacing: Spacing.xLarge))
    }

    private var ring: some View {
        ZStack {
            WeekRing(
                days: week.map(\.status.marker),
                initials: week.map { $0.day.formatted(.dateTime.weekday(.narrow)) },
                lineWidth: min(stroke, Size.weekRingStroke * Size.largestRing / Size.summaryRing)
            )
            VStack(spacing: Spacing.xxSmall) {
                Text(streak, format: .number)
                    .font(.statValue)
                    .foregroundStyle(Palette.primaryText)
                    .contentTransition(.numericText(value: Double(streak)))
                Text("dashboard.streak.caption", bundle: .module)
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            .lineLimit(1)
            .minimumScaleFactor(Self.minimumScale)
            .frame(maxWidth: ringSize * Self.innerWidth)
            // The ring stops growing at `largestRing`, so the text inside it does too.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("dashboard.streak.label \(streak)", bundle: .module))
        .accessibilityValue(Text(verbatim: week.map(spoken).formatted(.list(type: .and))))
    }

    private var caption: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text("dashboard.week.title", bundle: .module)
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
            Text("dashboard.week.fraction \(progress.done) \(progress.planned)", bundle: .module)
                .font(.statValue)
                .foregroundStyle(Palette.primaryText)
            Text("dashboard.week.unit", bundle: .module)
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text("dashboard.week.progress \(progress.done) \(progress.planned)", bundle: .module)
        )
    }

    private func spoken(_ day: (day: Date, status: PlanDay)) -> String {
        let date = day.day.formatted(.dateTime.weekday(.wide))
        return switch day.status {
        case .trained: String(localized: "dashboard.day.trained \(date)", bundle: .module)
        case .due: String(localized: "dashboard.day.due \(date)", bundle: .module)
        case .planned: String(localized: "dashboard.day.planned \(date)", bundle: .module)
        case .missed: String(localized: "dashboard.day.missed \(date)", bundle: .module)
        case .rest: String(localized: "dashboard.day.rest \(date)", bundle: .module)
        }
    }

    // A four-digit streak still fits between the segments.
    private static let minimumScale = 0.6
    private static let innerWidth = 0.5
}

extension PlanDay {
    var marker: DayMarker.Kind {
        switch self {
        case .trained: .done
        case .due: .due
        case .planned: .planned
        case .missed: .missed
        case .rest: .rest
        }
    }
}
