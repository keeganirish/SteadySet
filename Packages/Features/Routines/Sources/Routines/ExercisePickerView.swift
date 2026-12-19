import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// Picks an exercise by searching, browsing by muscle or filtering by equipment, or creates one.
/// The person's own exercises can be edited by swiping.
struct ExercisePickerView: View {
    @Bindable var model: ExercisePickerModel
    let onPick: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var isCreating = false
    @State private var editing: Exercise?

    var body: some View {
        NavigationStack {
            list
                .searchable(text: $model.query, prompt: Text("exercisePicker.search", bundle: .module))
                .navigationTitle(Text("exercisePicker.title", bundle: .module))
                .toolbar { toolbar }
                .sheet(isPresented: $isCreating) {
                    NewExerciseView(model: model, onCreated: pick)
                }
                .sheet(item: $editing) { exercise in
                    NewExerciseView(model: model, editing: exercise)
                }
                .failureAlert($model.failure)
                .task { await model.load() }
        }
    }

    private var list: some View {
        List {
            ForEach(model.sections) { section in
                Section {
                    ForEach(section.exercises) { exercise in
                        row(for: exercise)
                    }
                } header: {
                    Text(section.muscleGroup.titleKey, bundle: .module)
                }
            }
        }
    }

    private func row(for exercise: Exercise) -> some View {
        Button {
            pick(exercise)
        } label: {
            ExerciseRow(exercise: exercise)
        }
        .swipeActions {
            if model.isOwn(exercise) {
                Button {
                    editing = exercise
                } label: {
                    Text("exercisePicker.edit", bundle: .module)
                }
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
        ToolbarItemGroup(placement: .primaryAction) {
            equipmentMenu
            Button {
                isCreating = true
            } label: {
                Label {
                    Text("exercisePicker.new", bundle: .module)
                } icon: {
                    Image(systemName: "plus")
                }
            }
        }
    }

    private var equipmentMenu: some View {
        Menu {
            Picker(selection: $model.equipment) {
                Text("exercisePicker.allEquipment", bundle: .module).tag(Equipment?.none)
                ForEach(Equipment.allCases, id: \.self) { equipment in
                    Text(equipment.titleKey, bundle: .module).tag(Equipment?.some(equipment))
                }
            } label: {
                Text("exercisePicker.equipment", bundle: .module)
            }
        } label: {
            Label {
                Text("exercisePicker.equipment", bundle: .module)
            } icon: {
                Image(
                    systemName: model.equipment == nil
                        ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill"
                )
            }
        }
    }

    private func pick(_ exercise: Exercise) {
        onPick(exercise)
        dismiss()
    }
}

private struct ExerciseRow: View {
    let exercise: Exercise

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(verbatim: exercise.name)
                .foregroundStyle(Palette.primaryText)
            Text(exercise.equipment.titleKey, bundle: .module)
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)
        }
        .frame(minHeight: Size.minimumTapTarget)
    }
}
