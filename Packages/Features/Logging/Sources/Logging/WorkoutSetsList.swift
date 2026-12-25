import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// Every exercise of a workout with its sets, shared by the live workout and history editing.
struct WorkoutSetsList: View {
    let model: WorkoutLogModel
    /// Live workouts show checks, last-session hints and "repeat last set".
    let isLive: Bool
    /// Opens an exercise's progress chart; `nil` hides the chart button.
    var showProgress: ((UUID) -> Void)?
    @FocusState private var focus: SetField?
    @State private var plateTarget: PlateTarget?
    @State private var noteTarget: WorkoutSet?

    var body: some View {
        List {
            if !isLive, let endedAt = model.workout?.endedAt {
                Section { EndTimeRow(model: model, endedAt: endedAt) }
                    .listRowBackground(Palette.surface)
            }
            if isLive, !model.setList.sets.isEmpty {
                Section {
                    SessionProgress(exercises: model.setList.exercises)
                        .listRowInsets(
                            EdgeInsets(top: 0, leading: Spacing.large, bottom: 0, trailing: Spacing.large)
                        )
                        .listRowBackground(Color.clear)
                }
            }
            ForEach(model.setList.exercises) { group in
                section(for: group, isFirst: group.id == model.setList.exercises.first?.id)
            }
            if !model.setList.sets.isEmpty {
                WorkoutNoteSection(model: model)
                    .listRowBackground(Palette.surface)
            }
        }
        .screenBackground()
        .scrollDismissesKeyboard(.interactively)
        .keyboardDoneButton(Text("common.done", bundle: .module)) { focus = nil }
        .sheet(item: $plateTarget) { PlatesView(target: $0) }
        .setNoteAlert(for: $noteTarget, model: model)
    }

    private func section(for group: ExerciseSets, isFirst: Bool) -> some View {
        Section {
            if isLive {
                Group {
                    offerRow(for: group.exerciseID)
                    if isFirst { warmUpButton(for: group.exerciseID) }
                }
                .listRowBackground(Palette.surface)
            }
            ForEach(Array(group.sets.enumerated()), id: \.element.id) { index, set in
                // Warm-ups and working sets are numbered separately: "Warm-Up 1", then "Set 1".
                row(for: set, number: group.sets[...index].filter { $0.kind == set.kind }.count)
            }
            .onDelete { offsets in
                let ids = offsets.map { group.sets[$0].id }
                Task {
                    for id in ids { await model.removeSet(id) }
                }
            }
            if isLive {
                repeatButton(for: group.exerciseID)
                    .listRowBackground(Palette.surface)
            }
        } header: {
            header(for: group.exerciseID)
        }
    }

    private func header(for exerciseID: UUID) -> some View {
        HStack {
            Text(verbatim: model.name(of: exerciseID))
                .font(.headline)
                .foregroundStyle(Palette.primaryText)
                .textCase(nil)
            Spacer()
            if isLive {
                SwapExerciseMenu(model: model, exerciseID: exerciseID)
            }
            if let showProgress {
                progressButton(for: exerciseID, show: showProgress)
            }
        }
    }

    private func progressButton(for exerciseID: UUID, show: @escaping (UUID) -> Void) -> some View {
        Button {
            show(exerciseID)
        } label: {
            Label {
                Text("progress.open", bundle: .module)
            } icon: {
                Image(systemName: "chart.xyaxis.line")
            }
            .labelStyle(.iconOnly)
            .frame(minWidth: Size.minimumTapTarget, minHeight: Size.minimumTapTarget)
        }
        .tint(Palette.accent)
        .accessibilityIdentifier("progress.open")
    }

    private func row(for set: WorkoutSet, number: Int) -> some View {
        SetRow(
            number: number,
            loggedSet: set,
            unit: model.unit(of: set.exerciseID),
            lastTime: isLive ? model.lastTime(for: set) : nil,
            isRecord: model.isRecord(set),
            focus: $focus,
            onWeight: { value in Task { await model.updateWeight(of: set.id, to: value) } },
            onReps: { reps in Task { await model.updateReps(of: set.id, to: reps) } },
            onToggle: isLive ? { Task { await model.toggleCompletion(of: set.id) } } : nil
        )
        .contextMenu { menu(for: set) }
    }

    @ViewBuilder private func menu(for set: WorkoutSet) -> some View {
        Button {
            noteTarget = set
        } label: {
            Label {
                Text(set.note == nil ? "log.note.add" : "log.note.edit", bundle: .module)
            } icon: {
                Image(systemName: "note.text")
            }
        }
        effortMenu(for: set)
        if model.isBarbell(set.exerciseID) {
            Button {
                plateTarget = PlateTarget(id: set.id, weight: set.weight, unit: model.unit(of: set.exerciseID))
            } label: {
                Label {
                    Text("plates.show", bundle: .module)
                } icon: {
                    Image(systemName: "scalemass")
                }
            }
        }
    }

    private func effortMenu(for set: WorkoutSet) -> some View {
        let rating = Binding<Double?>(
            get: { set.rpe },
            set: { rpe in Task { await model.updateEffort(of: set.id, to: rpe) } }
        )
        return Picker(selection: rating) {
            Text("log.effort.none", bundle: .module).tag(Double?.none)
            ForEach(WorkoutLogModel.effortRatings, id: \.self) { value in
                Text(value, format: .number).tag(Double?.some(value))
            }
        } label: {
            Label {
                Text("log.effort", bundle: .module)
            } icon: {
                Image(systemName: "gauge.with.dots.needle.67percent")
            }
        }
        .pickerStyle(.menu)
    }

    @ViewBuilder private func offerRow(for exerciseID: UUID) -> some View {
        if let increase = model.increases[exerciseID] {
            IncreaseOfferRow(
                increase: increase,
                unit: model.unit(of: exerciseID),
                onApply: { step in Task { await model.applyIncrease(step, to: exerciseID) } },
                onDismiss: { model.dismissIncrease(for: exerciseID) }
            )
        } else if model.harderVariations.contains(exerciseID) {
            IncreaseOfferRow(
                increase: nil,
                unit: model.unit(of: exerciseID),
                onApply: { _ in },
                onDismiss: { model.dismissHarderVariation(for: exerciseID) }
            )
        }
    }

    @ViewBuilder private func warmUpButton(for exerciseID: UUID) -> some View {
        if !model.warmUps(for: exerciseID).isEmpty {
            Button {
                Task { await model.addWarmUps(to: exerciseID) }
            } label: {
                Label {
                    Text("log.addWarmUps", bundle: .module)
                } icon: {
                    Image(systemName: "flame")
                }
                .frame(minHeight: Size.minimumTapTarget)
            }
            .tint(Palette.accent)
            .accessibilityIdentifier("log.addWarmUps")
        }
    }

    private func repeatButton(for exerciseID: UUID) -> some View {
        Button {
            Task { await model.repeatLastSet(of: exerciseID) }
        } label: {
            Label {
                Text("log.repeatLastSet", bundle: .module)
            } icon: {
                Image(systemName: "arrow.clockwise")
            }
            .frame(minHeight: Size.minimumTapTarget)
        }
        .tint(Palette.accent)
        .accessibilityIdentifier("log.repeatLastSet")
    }
}
