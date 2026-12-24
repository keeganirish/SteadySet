import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// The workout in progress: every set prefilled, one tap to check off, rest timer in reach.
///
/// Logging doesn't own an exercise picker or the places, so the app supplies the sheets for both.
public struct WorkoutLogView<Picker: View, PlaceForm: View>: View {
    @Bindable private var model: WorkoutLogModel
    @State private var isFinishing = false
    @State private var isAddingExercise = false
    @State private var isReordering = false
    @State private var isSwitchingPlace = false
    private let exercisePicker: (@escaping (Exercise) -> Void) -> Picker
    private let placeForm: (Routine, Date) -> PlaceForm

    /// A screen for `model`'s workout in progress; `exercisePicker` builds the sheet that adds
    /// an exercise, given what to do with the one picked. `placeForm` builds the sheet that moves
    /// the routine to another place on the workout's date.
    public init(
        model: WorkoutLogModel,
        exercisePicker: @escaping (@escaping (Exercise) -> Void) -> Picker,
        placeForm: @escaping (Routine, Date) -> PlaceForm
    ) {
        self.model = model
        self.exercisePicker = exercisePicker
        self.placeForm = placeForm
    }

    /// Sets by exercise, the rest bar while resting, and Finish; once saved, the workout's recap.
    public var body: some View {
        Group {
            if let recap = model.recap, !model.isActive {
                WorkoutRecapView(model: model, recap: recap) { model.recap = nil }
            } else {
                log
            }
        }
        // On both screens, since a routine that couldn't be updated is reported over the recap.
        .failureAlert($model.failure)
    }

    private var log: some View {
        NavigationStack {
            WorkoutSetsList(model: model, isLive: true)
                .navigationTitle(model.title)
                .overlay { emptyState }
                .toolbar { toolbar }
                .safeAreaInset(edge: .bottom) { restBar }
                .animation(Motion.smooth, value: model.rest.endsAt)
                .sensoryFeedback(.success, trigger: model.rest.finishedCount)
                .finishDialog(isPresented: $isFinishing, model: model)
                .sheet(isPresented: $isReordering) { ReorderExercisesView(model: model) }
                .sheet(isPresented: $isSwitchingPlace) {
                    if let routine = model.routine, let workout = model.workout {
                        placeForm(routine, workout.startedAt)
                    }
                }
                .sheet(isPresented: $isAddingExercise) {
                    exercisePicker { exercise in Task { await model.addExercise(exercise) } }
                }
        }
    }

    private var canReorder: Bool { model.setList.exercises.count > 1 }

    private var menu: some View {
        Menu {
            if canReorder {
                menuItem("log.reorder", icon: "arrow.up.arrow.down", identifier: "log.reorder") {
                    isReordering = true
                }
            }
            if model.canTrainElsewhere {
                menuItem("log.trainElsewhere", icon: "mappin.and.ellipse", identifier: "log.trainElsewhere") {
                    isSwitchingPlace = true
                }
            }
        } label: {
            Label {
                Text("log.more", bundle: .module)
            } icon: {
                Image(systemName: "ellipsis.circle")
            }
        }
        .accessibilityIdentifier("log.more")
    }

    private func menuItem(
        _ title: LocalizedStringKey,
        icon: String,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label {
                Text(title, bundle: .module)
            } icon: {
                Image(systemName: icon)
            }
        }
        .accessibilityIdentifier(identifier)
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Button {
                isAddingExercise = true
            } label: {
                Label {
                    Text("log.addExercise", bundle: .module)
                } icon: {
                    Image(systemName: "plus")
                }
            }
            .accessibilityIdentifier("log.addExercise")
        }
        if canReorder || model.canTrainElsewhere {
            ToolbarItem(placement: .navigation) { menu }
        }
        ToolbarItem(placement: .principal) {
            if let startedAt = model.workout?.startedAt {
                Text(startedAt, style: .timer)
                    .font(.setHint)
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityLabel(Text("log.elapsed", bundle: .module))
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button {
                isFinishing = true
            } label: {
                Text("log.finish", bundle: .module)
            }
            .tint(Palette.accent)
            .accessibilityIdentifier("log.finish")
        }
    }

    @ViewBuilder private var emptyState: some View {
        if model.setList.sets.isEmpty {
            ContentUnavailableView {
                Text("log.empty.title", bundle: .module)
            } description: {
                Text("log.empty.message", bundle: .module)
            } actions: {
                Button {
                    isAddingExercise = true
                } label: {
                    Text("log.addExercise", bundle: .module)
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.accentFill)
            }
        }
    }

    @ViewBuilder private var restBar: some View {
        if let endsAt = model.rest.endsAt {
            RestTimerBar(timer: model.rest, endsAt: endsAt)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}

extension WorkoutLogModel {
    /// The routine's name, or a generic title for a workout started without one.
    var title: Text {
        guard let name = routine?.name else { return Text("history.untitled", bundle: .module) }
        return Text(verbatim: name)
    }
}

extension View {
    /// Asks how to finish: save, save and update the routine, or discard.
    ///
    /// With nothing checked off there's nothing to save, so only discarding is offered.
    func finishDialog(isPresented: Binding<Bool>, model: WorkoutLogModel) -> some View {
        confirmationDialog(
            Text("log.finish.title", bundle: .module),
            isPresented: isPresented,
            titleVisibility: .visible
        ) {
            finishActions(model: model)
        } message: {
            if let lastSet = model.forgottenSince {
                Text(
                    "log.finish.forgottenMessage \(lastSet, format: .dateTime.weekday(.wide).hour().minute())",
                    bundle: .module
                )
            } else if model.hasCompletedSets {
                Text("log.finish.message", bundle: .module)
            } else {
                Text("log.finish.emptyMessage", bundle: .module)
            }
        }
    }

    @ViewBuilder private func finishActions(model: WorkoutLogModel) -> some View {
        if model.hasCompletedSets {
            Button {
                Task { await model.finish(updatingRoutine: false) }
            } label: {
                Text("log.finish.save", bundle: .module)
            }
            if model.routine != nil {
                Button {
                    Task { await model.finish(updatingRoutine: true) }
                } label: {
                    Text("log.finish.saveAndUpdate", bundle: .module)
                }
            }
        }
        Button(role: .destructive) {
            Task { await model.discard() }
        } label: {
            Text("log.finish.discard", bundle: .module)
        }
    }
}
