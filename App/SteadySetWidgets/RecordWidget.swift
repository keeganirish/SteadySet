import DesignSystem
import Snapshot
import SwiftUI
import WidgetKit

/// The most recent personal record: the exercise, the set and what kind of record it was.
struct RecordWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetKind.record, provider: SummaryProvider()) { entry in
            RecordWidgetView(progress: entry.progress)
                .containerBackground(Palette.surface, for: .widget)
        }
        .configurationDisplayName(Text("widget.record.name"))
        .description(Text("widget.record.description"))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

private struct RecordWidgetView: View {
    let progress: ProgressSnapshot?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Label {
                Text("widget.record.name")
            } icon: {
                Image(systemName: "trophy.fill")
                    .foregroundStyle(Palette.accent)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Palette.secondaryText)
            Spacer(minLength: 0)
            if let progress, let record = progress.record {
                details(record, unit: progress.unit)
            } else {
                Text("widget.record.empty")
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func details(_ record: ProgressSnapshot.Record, unit: ProgressSnapshot.Unit) -> some View {
        Text(verbatim: record.exercise)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.primaryText)
            .lineLimit(Self.nameLines)
        Text("widget.record.set \(record.weight, format: WeightText.format) \(unit.symbol) \(record.reps)")
            .font(.setValue)
            .foregroundStyle(Palette.primaryText)
            .minimumScaleFactor(Self.minimumScale)
        Text("widget.record.detail \(record.kind.title) \(record.date, format: .dateTime.month(.abbreviated).day())")
            .font(.caption)
            .foregroundStyle(Palette.secondaryText)
    }

    // Long exercise names and heavy weights still fit the small widget.
    private static let minimumScale = 0.7
    private static let nameLines = 2
}

extension ProgressSnapshot.RecordKind {
    var title: Text {
        switch self {
        case .heaviestWeight: Text("widget.record.kind.heaviest")
        case .mostRepsAtWeight: Text("widget.record.kind.reps")
        case .estimatedOneRepMax: Text("widget.record.kind.estimate")
        case .setVolume: Text("widget.record.kind.volume")
        }
    }
}

extension ProgressSnapshot.Unit {
    var symbol: Text {
        switch self {
        case .kilograms: Text("widget.unit.kilograms")
        case .pounds: Text("widget.unit.pounds")
        }
    }
}
