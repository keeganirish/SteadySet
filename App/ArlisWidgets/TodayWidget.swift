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
                .containerBackground(Palette.surface, for: .widget)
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

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            if let next = entry.summary?.next {
                RoutineSummary(next: next, now: entry.date, isStarted: entry.activeRoutineID == next.routineID)
            } else {
                Text("widget.today.empty")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            if family == .systemLarge, let summary = entry.summary {
                Spacer(minLength: 0)
                Text("widget.streak.days \(summary.streak)")
                    .font(.headline)
                    .foregroundStyle(Palette.primaryText)
                HStack(spacing: Spacing.xxSmall) {
                    ForEach(summary.week, id: \.date) { day in
                        WeekDayColumn(day: day, isCompact: false)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct RoutineSummary: View {
    let next: SummarySnapshot.Next
    let now: Date
    let isStarted: Bool
    @Environment(\.calendar) private var calendar
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            when
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.accent)
            Text(next.name)
                .font(.headline)
                .foregroundStyle(Palette.primaryText)
                .lineLimit(Self.nameLines)
            Text("widget.today.exercises \(next.exerciseCount)")
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
            if family != .systemLarge { Spacer(minLength: 0) }
            action
        }
    }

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
            .foregroundStyle(Palette.accent)
        } else {
            Button(intent: StartWorkoutIntent(routineID: next.routineID)) {
                Text("widget.today.start")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accentFill)
            .invalidatableContent()
        }
    }

    private var when: Text {
        guard let day = next.day else { return Text("widget.today.upNext") }
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: day).day
        return switch days {
        case 0: Text("widget.today.today")
        case 1: Text("widget.today.tomorrow")
        default: Text(day, format: .dateTime.weekday(.wide))
        }
    }
}
