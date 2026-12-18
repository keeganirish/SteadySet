import SwiftUI

/// SteadySet's thin ring: rest countdowns now, the weekly streak later.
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
                .stroke(Palette.accent.opacity(0.18), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Palette.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .animation(Motion.smooth, value: progress)
        .accessibilityHidden(true)
    }
}
