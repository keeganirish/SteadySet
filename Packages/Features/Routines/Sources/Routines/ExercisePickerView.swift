import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// Picks an exercise by searching, browsing by muscle or filtering by equipment, or creates one.
/// The person's own exercises can be edited or deleted by swiping.
public struct ExercisePickerView: View {
    @Bindable private var model: ExercisePickerModel
    private let onPick: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var isCreating = false
    @State private var editing: Exercise?
    @State private var deleting: Exercise?

    /// A picker driven by `model` that passes the chosen exercise to `onPick` and closes.
    public init(model: ExercisePickerModel, onPick: @escaping (Exercise) -> Void) {
        self.model = model
        self.onPick = onPick
    }

    /// The searchable list with its equipment filter and new exercise button.
    public var body: some View {
        NavigationStack {
            list
                .searchable(text: $model.query, prompt: Text("exercisePicker.search", bundle: .module))
                .screenBackground()
                .navigationTitle(Text("exercisePicker.title", bundle: .module))
                .toolbar { toolbar }
                .sheet(isPresented: $isCreating) {
                    NewExerciseView(model: model, onCreated: pick)
                }
                .sheet(item: $editing) { exercise in
                    NewExerciseView(model: model, editing: exercise)
                }
                .deleteDialog(for: $deleting, model: model)
                .failureAlert($model.failure)
                .task { await model.load() }
        }
    }

    private var list: some View {
        List {
            Group {
                ForEach(model.sections) { section in
                    Section {
                        ForEach(section.exercises) { exercise in
                            row(for: exercise)
                        }
                    } header: {
                        section.muscleGroup.title
                    }
                }
            }
            .listRowBackground(Palette.surface)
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
                Button(role: .destructive) {
                    deleting = exercise
                } label: {
                    Text("exercisePicker.delete", bundle: .module)
                }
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

extension View {
    /// Asks before deleting, since the exercise also leaves every routine that uses it.
    func deleteDialog(for exercise: Binding<Exercise?>, model: ExercisePickerModel) -> some View {
        confirmationDialog(
            Text("exercisePicker.delete.title", bundle: .module),
            isPresented: Binding {
                exercise.wrappedValue != nil
            } set: { isPresented in
                if !isPresented { exercise.wrappedValue = nil }
            },
            titleVisibility: .visible,
            presenting: exercise.wrappedValue
        ) { target in
            Button(role: .destructive) {
                Task { await model.remove(target) }
            } label: {
                Text("exercisePicker.delete.confirm", bundle: .module)
            }
        } message: { _ in
            Text("exercisePicker.delete.message", bundle: .module)
        }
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
