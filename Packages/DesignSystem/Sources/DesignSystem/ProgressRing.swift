import SwiftUI

/// A thin ring that empties as a rest counts down, drawn on a ``Palette/panel``.
public struct ProgressRing: View {
    private let progress: Double
    private let lineWidth = Size.ringStroke

    /// A ring filled clockwise from the top to `progress`, clamped to 0...1.
    public init(progress: Double) {
        self.progress = min(max(progress, 0), 1)
    }

    /// A faint track with the filled arc on top.
    public var body: some View {
        ZStack {
            Circle()
                .stroke(Palette.panelTrack, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Palette.panelText, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .animation(Motion.smooth, value: progress)
        .accessibilityHidden(true)
    }
}
