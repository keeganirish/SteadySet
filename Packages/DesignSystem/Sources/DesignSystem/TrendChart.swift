import Charts
import SwiftUI

/// Values over time as a line over a fading fill, with the latest one marked.
public struct TrendChart: View {
    /// One value and the day it belongs to.
    public struct Point: Identifiable, Sendable {
        /// The day.
        public let date: Date
        /// The value in the unit the person reads.
        public let value: Double

        /// Identified by date.
        public var id: Date { date }

        /// `value` on `date`.
        public init(date: Date, value: Double) {
            self.date = date
            self.value = value
        }
    }

    private let points: [Point]
    private let dateLabel: Text
    private let valueLabel: Text

    /// A chart of `points`, oldest first; the labels name the axes to VoiceOver.
    public init(points: [Point], dateLabel: Text, valueLabel: Text) {
        self.points = points
        self.dateLabel = dateLabel
        self.valueLabel = valueLabel
    }

    /// The line, its fill and the latest point.
    public var body: some View {
        let range = Self.range(of: points.map(\.value))
        Chart {
            ForEach(points) { point in
                marks(for: point, above: range.lowerBound)
            }
            if let latest = points.last {
                PointMark(
                    x: .value(dateLabel, latest.date, unit: .day),
                    y: .value(valueLabel, latest.value)
                )
                .accessibilityHidden(true)
            }
        }
        .foregroundStyle(Palette.accent)
        .chartYScale(domain: range)
        .frame(height: Size.progressChart)
    }

    @ChartContentBuilder private func marks(for point: Point, above floor: Double) -> some ChartContent {
        AreaMark(
            x: .value(dateLabel, point.date, unit: .day),
            yStart: .value(valueLabel, floor),
            yEnd: .value(valueLabel, point.value)
        )
        .foregroundStyle(Self.fill)
        .accessibilityHidden(true)
        LineMark(
            x: .value(dateLabel, point.date, unit: .day),
            y: .value(valueLabel, point.value)
        )
        .lineStyle(StrokeStyle(lineWidth: Size.trendStroke, lineCap: .round, lineJoin: .round))
    }

    /// The values with room above and below. It doesn't start at zero, where a few pounds of
    /// progress on a heavy lift would look flat.
    nonisolated static func range(of values: [Double]) -> ClosedRange<Double> {
        let low = values.min() ?? 0
        let high = values.max() ?? 0
        let spread = max(high - low, high * minimumSpread, 1)
        return max(low - spread * margin, 0)...(high + spread * margin)
    }

    // Without a minimum, one pound of difference would fill the whole chart.
    nonisolated private static let minimumSpread = 0.1
    nonisolated private static let margin = 0.25

    private static let fill = LinearGradient(
        colors: [Palette.accent.opacity(0.25), Palette.accent.opacity(0)],
        startPoint: .top,
        endPoint: .bottom
    )
}
