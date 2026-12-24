import DesignSystem
import Domain
import SwiftUI

/// How much of the workout is done: one bar per set, grouped by exercise.
struct SessionProgress: View {
    let exercises: [ExerciseSets]

    private var sets: [WorkoutSet] { exercises.flatMap(\.sets) }
    private var done: Int { sets.count { $0.completedAt != nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.small) {
                ForEach(exercises) { exercise in
                    HStack(spacing: Spacing.xxSmall) {
                        ForEach(exercise.sets) { set in
                            Capsule()
                                .fill(Palette.accent.opacity(set.completedAt == nil ? Self.openOpacity : 1))
                        }
                    }
                }
            }
            .frame(height: Size.bar)
            Text("log.progress \(done) \(sets.count)", bundle: .module)
                .font(.setHint)
                .foregroundStyle(Palette.secondaryText)
                .contentTransition(.numericText(value: Double(done)))
        }
        .animation(Motion.snappy, value: done)
        .accessibilityElement(children: .combine)
    }

    private static let openOpacity = 0.2
}
