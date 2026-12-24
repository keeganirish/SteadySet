import SwiftUI

/// The app icon's ring: one segment per day of the week, clockwise from the top, each drawn by
/// what the day came to. Kinds differ in shape as well as colour, as ``DayMarker``'s do.
public struct WeekRing: View {
    /// The ring as it is on the app icon, for places without a week to show.
    public static let mark = Self(
        days: [.done, .done, .done, .done, .done, .planned, .planned],
        lineWidth: Size.weekRingStroke
    )

    private let days: [DayMarker.Kind]
    private let initials: [String]
    private let lineWidth: CGFloat
    // The letters sit outside the segments, so they take their height off the radius.
    @ScaledMetric(relativeTo: .caption2) private var initialSize = Size.weekRingInitial

    /// A ring of `days` in week order, filling the frame it's given. `initials` label the days
    /// around the outside; leave them out where the ring is too small to read them.
    public init(days: [DayMarker.Kind], initials: [String] = [], lineWidth: CGFloat) {
        self.days = days
        self.initials = initials
        self.lineWidth = lineWidth
    }

    /// The segments, and the letters around them.
    public var body: some View {
        GeometryReader { proxy in
            let edge = min(proxy.size.width, proxy.size.height) / 2
            let radius = edge - lineWidth / 2 - (initials.isEmpty ? 0 : initialSize)
            ZStack {
                ForEach(days.indices, id: \.self) { index in
                    segment(index, radius: radius)
                }
                ForEach(initials.indices, id: \.self) { index in
                    initial(index, radius: edge - initialSize / 2)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(Motion.smooth, value: days)
        .accessibilityHidden(true)
    }

    @ViewBuilder private func segment(_ index: Int, radius: CGFloat) -> some View {
        let arc = DayArc(index: index, count: days.count, radius: radius, lineWidth: lineWidth)
        switch days[index] {
        case .done:
            arc.stroke(Palette.accent, style: arc.strokeStyle)
        case .due:
            arc.outline.stroke(Palette.accent, lineWidth: Size.weekRingOutline)
        case .planned:
            arc.stroke(Palette.accent.opacity(Self.plannedOpacity), style: arc.strokeStyle)
        case .missed, .rest:
            DayMarker(days[index])
                .offset(offset(of: index, radius: radius))
        }
    }

    private func initial(_ index: Int, radius: CGFloat) -> some View {
        Text(verbatim: initials[index])
            .font(.caption2.weight(days[index] == .due ? .bold : .medium))
            .foregroundStyle(days[index] == .due ? Palette.accent : Palette.secondaryText)
            .offset(offset(of: index, radius: radius))
    }

    private func offset(of index: Int, radius: CGFloat) -> CGSize {
        let angle = 2 * CGFloat.pi * CGFloat(index) / CGFloat(days.count)
        return CGSize(width: radius * sin(angle), height: -radius * cos(angle))
    }

    private static let plannedOpacity = 0.2
}

/// One day's arc, centred on its place around the ring.
private struct DayArc: Shape {
    let index: Int
    let count: Int
    let radius: CGFloat
    let lineWidth: CGFloat

    var strokeStyle: StrokeStyle { StrokeStyle(lineWidth: lineWidth, lineCap: .round) }

    /// The edge of the thick line, for a day that is due but not done.
    var outline: some Shape {
        stroke(style: StrokeStyle(lineWidth: lineWidth - Size.weekRingOutline, lineCap: .round))
    }

    func path(in rect: CGRect) -> Path {
        let step = 2 * CGFloat.pi / CGFloat(count)
        // Round caps reach half a line width past each end, so the ends pull in to leave a gap.
        let inset = (lineWidth + Size.weekRingGap) / 2 / max(radius, 1)
        let middle = step * CGFloat(index) - .pi / 2
        return Path { path in
            path.addArc(
                center: CGPoint(x: rect.midX, y: rect.midY),
                radius: max(radius, 0),
                startAngle: .radians(middle - step / 2 + inset),
                endAngle: .radians(middle + step / 2 - inset),
                clockwise: false
            )
        }
    }
}
