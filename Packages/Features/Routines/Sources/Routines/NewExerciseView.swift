import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// Adds an exercise of the person's own when the library doesn't have it.
struct NewExerciseView: View {
    let model: ExercisePickerModel
    let onCreated: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var muscleGroup = MuscleGroup.chest
    @State private var equipment = Equipment.barbell

    var body: some View {
        NavigationStack {
            form
                .tint(Palette.accent)
                .navigationTitle(Text("newExercise.title", bundle: .module))
                .toolbar { toolbar }
        }
    }

    private var form: some View {
        Form {
            TextField(text: $name, prompt: Text("newExercise.name.prompt", bundle: .module)) {
                Text("newExercise.name", bundle: .module)
            }
            Picker(selection: $muscleGroup) {
                ForEach(MuscleGroup.allCases, id: \.self) { muscle in
                    Text(muscle.titleKey, bundle: .module).tag(muscle)
                }
            } label: {
                Text("newExercise.muscle", bundle: .module)
            }
            Picker(selection: $equipment) {
                ForEach(Equipment.allCases, id: \.self) { equipment in
                    Text(equipment.titleKey, bundle: .module).tag(equipment)
                }
            } label: {
                Text("newExercise.equipment", bundle: .module)
            }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button {
                dismiss()
            } label: {
                Text("common.cancel", bundle: .module)
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button {
                Task { await save() }
            } label: {
                Text("common.save", bundle: .module)
            }
            .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    /// Dismissing the picker that presented this sheet closes both, so this view doesn't dismiss itself.
    private func save() async {
        guard let created = await model.create(name: name, muscleGroup: muscleGroup, equipment: equipment) else {
            dismiss()
            return
        }
        onCreated(created)
    }
}
