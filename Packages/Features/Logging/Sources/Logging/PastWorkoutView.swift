import DesignSystem
import LoggingViewModels
import SwiftUI

/// A finished workout opened from history to correct weights and reps, or remove sets.
struct PastWorkoutView: View {
    @Bindable var model: WorkoutLogModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            WorkoutSetsList(model: model, isLive: false)
                .navigationTitle(model.title)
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
