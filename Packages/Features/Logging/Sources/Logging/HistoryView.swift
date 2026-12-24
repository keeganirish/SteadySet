import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// Past workouts, newest first: search, open one to correct it, or delete with undo.
public struct HistoryView: View {
    @Bindable private var model: HistoryModel
    @State private var editing: WorkoutLogModel?
    @State private var showsCalendar = false
    private let onRepeat: (Workout) -> Void

    /// A history screen for `model`; `onRepeat` starts a new workout like the one chosen.
    public init(model: HistoryModel, onRepeat: @escaping (Workout) -> Void) {
        self.model = model
        self.onRepeat = onRepeat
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
                .toolbar { calendarToggle }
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
        } else if model.results.isEmpty && !showsCalendar {
            ContentUnavailableView.search(text: model.query)
        } else {
            list
        }
    }

    private var list: some View {
        List {
            Group {
                if showsCalendar {
                    Section {
                        HistoryCalendar(model: model)
                    }
                }
                ForEach(model.results) { entry in
                    row(for: entry)
                }
            }
            .listRowBackground(Palette.surface)
        }
        .screenBackground()
    }

    private func row(for entry: HistoryEntry) -> some View {
        Button {
            open(entry.workout)
        } label: {
            HistoryRow(entry: entry)
        }
        .contextMenu {
            repeatButton(entry.workout)
        }
        .swipeActions(edge: .leading) {
            repeatButton(entry.workout)
                .tint(Palette.accent)
        }
        .swipeActions {
            deleteButton(entry.workout)
        }
    }

    private var calendarToggle: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                showsCalendar.toggle()
                if !showsCalendar { model.selectedDay = nil }
            } label: {
                Label {
                    Text("history.calendar", bundle: .module)
                } icon: {
                    Image(systemName: showsCalendar ? "calendar.circle.fill" : "calendar")
                }
            }
            .accessibilityIdentifier("history.calendar.toggle")
            .disabled(model.isEmpty)
        }
    }

    private func deleteButton(_ workout: Workout) -> some View {
        Button(role: .destructive) {
            Task { await model.remove(workout) }
        } label: {
            Label {
                Text("common.delete", bundle: .module)
            } icon: {
                Image(systemName: "trash")
            }
        }
    }

    private func repeatButton(_ workout: Workout) -> some View {
        Button {
            onRepeat(workout)
        } label: {
            Label {
                Text("history.repeat", bundle: .module)
            } icon: {
                Image(systemName: "arrow.clockwise")
            }
        }
        .accessibilityIdentifier("history.repeat")
    }

    @ViewBuilder private var undoBanner: some View {
        if let deleted = model.recentlyDeleted {
            UndoBanner(
                message: Text("history.deleted", bundle: .module),
                actionTitle: Text("common.undo", bundle: .module),
                onUndo: { Task { await model.undoRemove() } },
                onDismiss: { model.dismissUndo() }
            )
            .id(deleted.id)  // A second delete gets its own full undo window.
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

    @ScaledMetric(relativeTo: .title2) private var tileWidth = Size.dateTile
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        layout {
            dateTile
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                title
                Text(verbatim: entry.exerciseNames.formatted(.list(type: .and)))
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(Self.summaryLineLimit)
                detail
                    .font(.setHint)
                    .foregroundStyle(Palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Spacing.xSmall)
        .contentShape(.rect)
    }

    /// Beside the date, or below it at accessibility text sizes.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xSmall))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.medium))
    }

    private var detail: Text {
        let weekday = Text(entry.workout.startedAt, format: .dateTime.weekday(.wide))
        let sets = Text("history.sets \(entry.setCount)", bundle: .module)
        return Text("history.detail \(weekday) \(sets)", bundle: .module)
    }

    private var dateTile: some View {
        VStack(spacing: Spacing.xxSmall) {
            Text(entry.workout.startedAt, format: .dateTime.month(.abbreviated))
                .font(.caption.weight(.semibold))
                .foregroundStyle(Palette.accent)
            Text(entry.workout.startedAt, format: .dateTime.day())
                .font(.dateValue)
                .foregroundStyle(Palette.primaryText)
        }
        .frame(minWidth: tileWidth)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(entry.workout.startedAt, format: .dateTime.month(.wide).day()))
    }

    @ViewBuilder private var title: some View {
        if let name = entry.routineName {
            Text(verbatim: name).font(.headline).foregroundStyle(Palette.primaryText)
        } else {
            Text("history.untitled", bundle: .module).font(.headline).foregroundStyle(Palette.primaryText)
        }
    }
}
