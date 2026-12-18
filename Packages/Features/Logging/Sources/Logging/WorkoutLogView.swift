import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// The workout in progress: every set prefilled, one tap to check off, rest timer in reach.
public struct WorkoutLogView: View {
    @Bindable private var model: WorkoutLogModel
    @State private var isFinishing = false

    /// A screen for `model`'s workout in progress.
    public init(model: WorkoutLogModel) {
        self.model = model
    }

    /// Sets by exercise, the rest bar while resting, and Finish.
    public var body: some View {
        NavigationStack {
            WorkoutSetsList(model: model, isLive: true)
                .navigationTitle(Text(verbatim: model.routine?.name ?? ""))
                .toolbar { toolbar }
                .safeAreaInset(edge: .bottom) { restBar }
                .animation(Motion.smooth, value: model.rest.endsAt)
                .sensoryFeedback(.success, trigger: model.rest.finishedCount)
                .finishDialog(isPresented: $isFinishing, model: model)
                .failureAlert($model.failure)
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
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

    @ViewBuilder private var restBar: some View {
        if let endsAt = model.rest.endsAt {
            RestTimerBar(timer: model.rest, endsAt: endsAt)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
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
            if model.hasCompletedSets {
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
