import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// Adds an exercise of the person's own when the library doesn't have it, or edits one.
struct NewExerciseView: View {
    let model: ExercisePickerModel
    private let editing: Exercise?
    private let onCreated: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var muscleGroup: MuscleGroup
    @State private var equipment: Equipment

    /// A form for a new exercise, passed to `onCreated` once saved.
    init(model: ExercisePickerModel, onCreated: @escaping (Exercise) -> Void) {
        self.init(model: model, editing: nil, onCreated: onCreated)
    }

    /// A form for changing `exercise`, which closes itself once saved.
    init(model: ExercisePickerModel, editing exercise: Exercise) {
        self.init(model: model, editing: exercise) { _ in }
    }

    private init(model: ExercisePickerModel, editing: Exercise?, onCreated: @escaping (Exercise) -> Void) {
        self.model = model
        self.editing = editing
        self.onCreated = onCreated
        _name = State(initialValue: editing?.name ?? "")
        _muscleGroup = State(initialValue: editing?.muscleGroup ?? .chest)
        _equipment = State(initialValue: editing?.equipment ?? .barbell)
    }

    var body: some View {
        NavigationStack {
            form
                .tint(Palette.accent)
                .screenBackground()
                .navigationTitle(Text(titleKey, bundle: .module))
                .toolbar { toolbar }
        }
    }

    private var titleKey: LocalizedStringKey {
        editing == nil ? "newExercise.title" : "editExercise.title"
    }

    private var form: some View {
        Form {
            Group {
                TextField(text: $name, prompt: Text("newExercise.name.prompt", bundle: .module)) {
                    Text("newExercise.name", bundle: .module)
                }
                Picker(selection: $muscleGroup) {
                    ForEach(MuscleGroup.allCases, id: \.self) { muscle in
                        muscle.title.tag(muscle)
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
            .listRowBackground(Palette.surface)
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

    /// Dismissing the picker that presented this sheet closes both, so this view doesn't dismiss
    /// itself after creating.
    private func save() async {
        if let editing {
            _ = await model.update(editing, name: name, muscleGroup: muscleGroup, equipment: equipment)
            dismiss()
            return
        }
        guard let created = await model.create(name: name, muscleGroup: muscleGroup, equipment: equipment) else {
            dismiss()
            return
        }
        onCreated(created)
    }
}
