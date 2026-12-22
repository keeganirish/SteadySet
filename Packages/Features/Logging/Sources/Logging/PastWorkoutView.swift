import DesignSystem
import LoggingViewModels
import SwiftUI

/// A finished workout opened from history to correct its end time, weights and reps, or remove sets.
struct PastWorkoutView: View {
    @Bindable var model: WorkoutLogModel
    @Environment(\.dismiss) private var dismiss
    @State private var charted: UUID?

    var body: some View {
        NavigationStack {
            WorkoutSetsList(model: model, isLive: false) { charted = $0 }
                .navigationTitle(model.title)
                .navigationDestination(item: $charted) { exerciseID in
                    ExerciseProgressView(model: model.progress(of: exerciseID), title: model.name(of: exerciseID))
                }
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text("common.done", bundle: .module)
                        }
                    }
                }
                .failureAlert($model.failure)
        }
    }
}
