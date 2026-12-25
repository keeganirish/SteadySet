import DesignSystem
import Snapshot
import SwiftUI
import WidgetKit

/// The routine due next with a Start button. Tapping anywhere else opens the app into that
/// workout, starting it if the button wasn't used.
struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.today, provider: SummaryProvider()) { entry in
            TodayWidgetView(entry: entry)
                .widgetURL(entry.summary?.next.flatMap { WorkoutLink.url(to: $0.routineID) })
        }
        .configurationDisplayName(Text("widget.today.name"))
        .description(Text("widget.today.description"))
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

private struct TodayWidgetView: View {
    let entry: SummaryEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.calendar) private var calendar

    private var next: SummarySnapshot.Next? { entry.summary?.next }
    private var daysUntil: Int? { next?.day.flatMap(daysUntil) }
    /// A routine without a day counts, since any day is right for it.
    private var isReady: Bool { next != nil && (daysUntil ?? 0) <= 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            routine
            if family == .systemLarge, let summary = entry.summary {
                LargeWeek(summary: summary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) {
            if isReady && family != .systemLarge { Palette.panel } else { Palette.surface }
        }
    }

    @ViewBuilder private var routine: some View {
        if let next {
            let summary = RoutineSummary(
                next: next,
                daysUntil: daysUntil,
                isStarted: entry.activeRoutineID == next.routineID,
                isPanel: isReady
            )
            // The large widget also shows the week, so only the routine's part is the panel.
            if isReady && family == .systemLarge {
                summary
                    .padding(Spacing.large)
                    .background(Palette.panel, in: .rect(cornerRadius: Radius.medium, style: .continuous))
            } else {
                summary
            }
        } else {
            Text("widget.today.empty")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private func daysUntil(_ day: Date) -> Int? {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: entry.date), to: day).day
    }
}

/// The streak and each day of this week, under the routine in the large widget.
private struct LargeWeek: View {
    let summary: SummarySnapshot.Entry

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(summary.streak, format: .number)
                    .font(.statValue)
                    .foregroundStyle(Palette.primaryText)
                Text("widget.streak.caption")
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            .accessibilityElement(children: .combine)
            HStack(spacing: Spacing.xxSmall) {
                ForEach(summary.week, id: \.date) { day in
                    WeekDayColumn(day: day, isCompact: false)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

private struct RoutineSummary: View {
    let next: SummarySnapshot.Next
    let daysUntil: Int?
    let isStarted: Bool
    let isPanel: Bool
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            when
                .font(.caption.weight(.semibold))
                .foregroundStyle(supportingText)
            Text(next.name)
                .font(.headline)
                .foregroundStyle(isPanel ? Palette.panelText : Palette.primaryText)
                .lineLimit(Self.nameLines)
            Text("widget.today.exercises \(next.exerciseCount)")
                .font(.caption)
                .foregroundStyle(supportingText)
            if family != .systemLarge { Spacer(minLength: 0) }
            action
        }
    }

    private var supportingText: Color { isPanel ? Palette.panelSecondaryText : Palette.secondaryText }

    // Long routine names wrap once, then truncate, so the Start button keeps its place.
    private static let nameLines = 2

    @ViewBuilder private var action: some View {
        if isStarted {
            Label {
                Text("widget.today.started")
            } icon: {
                Image(systemName: "figure.strengthtraining.traditional")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(isPanel ? Palette.panelText : Palette.accent)
        } else {
            Button(intent: StartWorkoutIntent(routineID: next.routineID)) {
                Text("widget.today.start")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.capsule(isPanel ? .panelPrimary : .secondary))
            .invalidatableContent()
        }
    }

    private var when: Text {
        guard let day = next.day else { return Text("widget.today.upNext") }
        return switch daysUntil {
        case 0: Text("widget.today.today")
        case 1: Text("widget.today.tomorrow")
        default: Text(day, format: .dateTime.weekday(.wide))
        }
    }
}
