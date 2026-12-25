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
                Group {
                    if !model.isVersion { name }
                    exercises
                    if !model.isVersion { categoryPicker }
                }
                .listRowBackground(Palette.surface)
            }
            .tint(Palette.accent)
            .screenBackground()
            .navigationTitle(title)
            .toolbar { toolbar }
            .sheet(item: $picker) { picker in
                ExercisePickerView(model: picker) { model.add($0) }
            }
            .failureAlert($model.failure)
            .task { await model.load() }
        }
        .interactiveDismissDisabled(model.hasChanges)
    }

    private var title: Text {
        if model.isVersion { return Text(verbatim: model.name) }
        return model.isNew
            ? Text("routineEditor.newTitle", bundle: .module) : Text("routineEditor.editTitle", bundle: .module)
    }

    private var name: some View {
        Section {
            TextField(text: $model.name, prompt: Text("routineEditor.name.prompt", bundle: .module)) {
                Text("routineEditor.name", bundle: .module)
            }
            .accessibilityIdentifier("routineEditor.name")
        }
    }

    private var exercises: some View {
        Section {
            ForEach($model.entries) { $entry in
                row(for: $entry)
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

    private var categoryPicker: some View {
        Section {
            Picker(selection: $model.category) {
                Text("routineEditor.category.automatic", bundle: .module).tag(RoutineCategory?.none)
                ForEach(RoutineCategory.allCases, id: \.self) { category in
                    Text(category.titleKey, bundle: .module).tag(RoutineCategory?.some(category))
                }
            } label: {
                Text("routineEditor.category", bundle: .module)
            }
            .accessibilityIdentifier("routineEditor.category")
        } footer: {
            Text("routineEditor.category.footer", bundle: .module)
        }
    }

    private func row(for entry: Binding<RoutineExercise>) -> some View {
        let value = entry.wrappedValue
        return RoutineEntryRow(
            entry: entry,
            name: model.catalog[value.exerciseID]?.name ?? "",
            rest: model.rest(of: value),
            unit: model.unit(of: value),
            onAdjustRest: { longer in model.adjustRest(of: value.id, longer: longer) },
            onStartingWeight: { weight in model.setStartingWeight(weight, for: value.id) }
        )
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
    let unit: WeightUnit
    let onAdjustRest: (_ longer: Bool) -> Void
    let onStartingWeight: (Double?) -> Void
    @State private var startingWeight: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            Text(verbatim: name)
                .font(.headline)
            Stepper(value: $entry.targetSets, in: RoutineExercise.targetSetsRange) {
                Text("routineEditor.sets \(entry.targetSets)", bundle: .module)
                    .font(.body.monospacedDigit())
            }
            repRangeSteppers
            startingWeightField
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

    private var typedWeight: Weight? {
        startingWeight.flatMap { Weight($0, unit) }
    }

    // Blank is a valid answer: the first session fills it in from what was lifted.
    private var startingWeightField: some View {
        LabeledContent {
            HStack(spacing: Spacing.xSmall) {
                TextField(
                    value: $startingWeight,
                    format: WeightText.format,
                    prompt: Text("routineEditor.startingWeight.prompt", bundle: .module)
                ) {
                    Text("routineEditor.startingWeight", bundle: .module)
                }
                .numberEntry(allowsDecimal: true)
                .multilineTextAlignment(.trailing)
                .font(.body.monospacedDigit())
                .frame(width: Size.valueField)
                Text(unit.symbolKey, bundle: .module)
                    .foregroundStyle(Palette.secondaryText)
            }
        } label: {
            Text("routineEditor.startingWeight", bundle: .module)
        }
        .frame(minHeight: Size.minimumTapTarget)
        .onAppear { startingWeight = entry.targetWeight?.value(in: unit) }
        .onChange(of: startingWeight) { _, value in onStartingWeight(value) }
        .onChange(of: entry.targetWeight) { _, weight in
            // Pounds don't convert to whole grams and back exactly, so writing 2 lb back
            // mid-typing would drop the point from "2.5".
            if typedWeight != weight { startingWeight = weight?.value(in: unit) }
        }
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
