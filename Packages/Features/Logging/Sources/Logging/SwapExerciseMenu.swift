import DesignSystem
import LoggingViewModels
import SwiftUI

/// Header menu of a live workout's exercise that swaps it for another of the same muscle group.
struct SwapExerciseMenu: View {
    let model: WorkoutLogModel
    let exerciseID: UUID

    var body: some View {
        let alternatives = model.alternatives(to: exerciseID)
        if !alternatives.isEmpty {
            Menu {
                Section {
                    ForEach(alternatives) { exercise in
                        Button(exercise.name) {
                            Task { await model.swap(exerciseID, for: exercise) }
                        }
                    }
                } header: {
                    Text("log.swap", bundle: .module)
                }
            } label: {
                Label {
                    Text("log.swap", bundle: .module)
                } icon: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                }
                .labelStyle(.iconOnly)
                .frame(minWidth: Size.minimumTapTarget, minHeight: Size.minimumTapTarget)
            }
            .tint(Palette.accent)
            .accessibilityIdentifier("log.swap")
        }
    }
}
