import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// Past workouts, newest first: search, open one to correct it, or delete with undo.
public struct HistoryView: View {
    @Bindable private var model: HistoryModel
    @State private var editing: WorkoutLogModel?

    /// A history screen for `model`.
    public init(model: HistoryModel) {
        self.model = model
    }

    /// The list, an empty state, or "no results" for a search.
    public var body: some View {
        NavigationStack {
            content
                .background(Palette.background)
                .navigationTitle(Text("history.title", bundle: .module))
                .searchable(text: $model.query, prompt: Text("history.search", bundle: .module))
                .safeAreaInset(edge: .bottom) { undoBanner }
                .animation(Motion.smooth, value: model.recentlyDeleted?.id)
                .sheet(item: $editing, onDismiss: reload) { editor in
                    PastWorkoutView(model: editor)
                }
                .failureAlert($model.failure)
                .task { await model.load() }
        }
    }

    @ViewBuilder private var content: some View {
        if model.isEmpty {
            ContentUnavailableView {
                Label {
                    Text("history.empty.title", bundle: .module)
                } icon: {
                    Image(systemName: "figure.strengthtraining.traditional")
                }
            } description: {
                Text("history.empty.message", bundle: .module)
            }
            .accessibilityIdentifier("history.empty")
        } else if model.results.isEmpty {
            ContentUnavailableView.search(text: model.query)
        } else {
            list
        }
    }

    private var list: some View {
        List(model.results) { entry in
            Button {
                open(entry.workout)
            } label: {
                HistoryRow(entry: entry)
            }
            .swipeActions {
                Button(role: .destructive) {
                    Task { await model.remove(entry.workout) }
                } label: {
                    Label {
                        Text("common.delete", bundle: .module)
                    } icon: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    @ViewBuilder private var undoBanner: some View {
        if model.recentlyDeleted != nil {
            UndoBanner(
                message: Text("history.deleted", bundle: .module),
                actionTitle: Text("common.undo", bundle: .module),
                onUndo: { Task { await model.undoRemove() } },
                onDismiss: { model.dismissUndo() }
            )
        }
    }

    private func open(_ workout: Workout) {
        let editor = model.makeEditor()
        editing = editor
        Task { await editor.open(workout) }
    }

    private func reload() {
        Task { await model.load() }
    }
}

private struct HistoryRow: View {
    private static let summaryLineLimit = 2

    let entry: HistoryEntry

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack {
                title
                Spacer()
                Text(entry.workout.startedAt, format: .dateTime.weekday(.abbreviated).month().day())
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            Text(verbatim: entry.exerciseNames.formatted(.list(type: .and)))
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
                .lineLimit(Self.summaryLineLimit)
            Text("history.sets \(entry.setCount)", bundle: .module)
                .font(.setHint)
                .foregroundStyle(Palette.secondaryText)
        }
        .padding(.vertical, Spacing.xSmall)
        .contentShape(.rect)
    }

    @ViewBuilder private var title: some View {
        if let name = entry.routineName {
            Text(verbatim: name).font(.headline).foregroundStyle(Palette.primaryText)
        } else {
            Text("history.untitled", bundle: .module).font(.headline).foregroundStyle(Palette.primaryText)
        }
    }
}
