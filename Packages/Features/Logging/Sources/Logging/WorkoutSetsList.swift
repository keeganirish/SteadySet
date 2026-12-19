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

    var body: some View {
        List {
            ForEach(model.setList.exercises) { group in
                section(for: group)
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.background)
        .scrollDismissesKeyboard(.interactively)
        .keyboardDoneButton(Text("common.done", bundle: .module)) { focus = nil }
        .sheet(item: $plateTarget) { PlatesView(target: $0) }
    }

    private func section(for group: ExerciseSets) -> some View {
        Section {
            if isLive {
                offerRow(for: group.exerciseID)
            }
            ForEach(Array(group.sets.enumerated()), id: \.element.id) { index, set in
                row(for: set, number: index + 1)
            }
            .onDelete { offsets in
                let ids = offsets.map { group.sets[$0].id }
                Task {
                    for id in ids { await model.removeSet(id) }
                }
            }
            if isLive {
                repeatButton(for: group.exerciseID)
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
            if let showProgress {
                Button {
                    showProgress(exerciseID)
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
        }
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
        .contextMenu {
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
