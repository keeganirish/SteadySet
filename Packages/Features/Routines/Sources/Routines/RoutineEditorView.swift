import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// Creates or edits a routine: its name, exercises, and each exercise's targets and rest.
struct RoutineEditorView: View {
    @Bindable var model: RoutineEditorModel
    @Environment(\.dismiss) private var dismiss
    @State private var picker: ExercisePickerModel?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(text: $model.name, prompt: Text("routineEditor.name.prompt", bundle: .module)) {
                        Text("routineEditor.name", bundle: .module)
                    }
                    .accessibilityIdentifier("routineEditor.name")
                }
                schedule
                exercises
            }
            .tint(Palette.accent)
            .navigationTitle(title)
            .toolbar { toolbar }
            .sheet(item: $picker) { picker in
                ExercisePickerView(model: picker) { model.add($0) }
            }
            .failureAlert($model.failure)
            .task { await model.load() }
        }
    }

    private var title: Text {
        model.isNew ? Text("routineEditor.newTitle", bundle: .module) : Text("routineEditor.editTitle", bundle: .module)
    }

    private var schedule: some View {
        Section {
            WeekdayPicker(selection: model.weekdays) { model.toggle($0) }
        } header: {
            Text("routineEditor.schedule", bundle: .module)
        } footer: {
            Text("routineEditor.schedule.footer", bundle: .module)
        }
    }

    private var exercises: some View {
        Section {
            ForEach($model.entries) { $entry in
                RoutineEntryRow(
                    entry: $entry,
                    name: model.catalog[entry.exerciseID]?.name ?? "",
                    rest: model.rest(of: entry),
                    onAdjustRest: { longer in model.adjustRest(of: entry.id, longer: longer) }
                )
            }
            .onDelete { model.removeEntries(at: $0) }
            .onMove { model.moveEntries(from: $0, to: $1) }
            Button {
                picker = model.makePicker()
            } label: {
                Label {
                    Text("routineEditor.addExercise", bundle: .module)
                } icon: {
                    Image(systemName: "plus.circle.fill")
                }
            }
            .accessibilityIdentifier("routineEditor.addExercise")
        } header: {
            Text("routineEditor.exercises", bundle: .module)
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
                Task {
                    if await model.save() { dismiss() }
                }
            } label: {
                Text("common.save", bundle: .module)
            }
            .disabled(!model.canSave)
            .accessibilityIdentifier("routineEditor.save")
        }
    }
}

private struct RoutineEntryRow: View {
    @Binding var entry: RoutineExercise
    let name: String
    let rest: Duration
    let onAdjustRest: (_ longer: Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(verbatim: name)
                .font(.headline)
            Stepper(value: $entry.targetSets, in: RoutineExercise.targetSetsRange) {
                Text("routineEditor.sets \(entry.targetSets)", bundle: .module)
                    .font(.body.monospacedDigit())
            }
            repRangeSteppers
            Stepper {
                Text("routineEditor.rest \(rest.formatted(.time(pattern: .minuteSecond)))", bundle: .module)
                    .font(.body.monospacedDigit())
            } onIncrement: {
                onAdjustRest(true)
            } onDecrement: {
                onAdjustRest(false)
            }
        }
        .padding(.vertical, Spacing.xSmall)
    }

    // Each end's stepper stops at the other end, so the range can never invert.
    @ViewBuilder private var repRangeSteppers: some View {
        let limits = RoutineExercise.targetRepsRange
        let range = entry.repRange
        Stepper(value: minReps, in: limits.lowerBound...range.upperBound) {
            Text("routineEditor.minReps \(range.lowerBound)", bundle: .module)
                .font(.body.monospacedDigit())
        }
        Stepper(value: maxReps, in: range.lowerBound...limits.upperBound) {
            Text("routineEditor.maxReps \(range.upperBound)", bundle: .module)
                .font(.body.monospacedDigit())
        }
    }

    private var minReps: Binding<Int> {
        Binding {
            entry.repRange.lowerBound
        } set: { low in
            entry.repRange = low...max(low, entry.repRange.upperBound)
        }
    }

    private var maxReps: Binding<Int> {
        Binding {
            entry.repRange.upperBound
        } set: { high in
            entry.repRange = min(high, entry.repRange.lowerBound)...high
        }
    }
}
