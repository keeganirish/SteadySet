import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// The routines tab: My Week, then every routine to start in one tap or edit.
public struct RoutineListView: View {
    @Bindable private var model: RoutineListModel
    @State private var editor: RoutineEditorModel?
    @State private var changingDay: Weekday?
    @Environment(\.calendar) private var calendar
    @State private var share: ShareRoutinesModel?
    private let onStart: (Routine?) -> Void
    private let onAutofill: () -> Void

    /// A list driven by `model`; `onStart` begins a workout from the chosen routine, or an
    /// empty one when given `nil`, and `onAutofill` opens a week filled from saved routines.
    public init(
        model: RoutineListModel,
        onStart: @escaping (Routine?) -> Void,
        onAutofill: @escaping () -> Void
    ) {
        self.model = model
        self.onStart = onStart
        self.onAutofill = onAutofill
    }

    /// The list, or an invitation to create the first routine.
    public var body: some View {
        NavigationStack {
            content
                .background(Palette.background)
                .navigationTitle(Text("routines.title", bundle: .module))
                .searchable(text: $model.query, prompt: Text("routines.search", bundle: .module))
                .toolbar { toolbar }
                .safeAreaInset(edge: .bottom) { undoBanner }
                .animation(Motion.smooth, value: model.undoable)
                .sheet(item: $editor, onDismiss: reload) { editor in
                    RoutineEditorView(model: editor)
                }
                .sheet(item: $changingDay) { dayPicker(for: $0) }
                .sheet(item: $share) { ShareRoutinesView(model: $0) }
                .failureAlert($model.failure)
                .task { await model.load() }
        }
    }

    private func dayPicker(for weekday: Weekday) -> some View {
        DayPickerView(
            dayName: weekday.name(in: calendar),
            choices: model.choices(for: weekday),
            current: model.week[weekday]?.id
        ) { routineID in
            Task { await model.plan(routineID, on: weekday) }
        }
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        if model.canShare {
            ToolbarItem(placement: .primaryAction) {
                shareButton(for: nil)
                    .accessibilityIdentifier("routines.share")
            }
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                editor = model.makeEditor(for: nil)
            } label: {
                Label {
                    Text("routines.new", bundle: .module)
                } icon: {
                    Image(systemName: "plus")
                }
            }
            .accessibilityIdentifier("routines.new")
        }
    }

    private func reload() {
        Task { await model.load() }
    }

    @ViewBuilder private var content: some View {
        if model.week.routines.isEmpty {
            ContentUnavailableView {
                Label {
                    Text("routines.empty.title", bundle: .module)
                } icon: {
                    Image(systemName: "list.bullet.rectangle.portrait")
                }
            } description: {
                Text("routines.empty.message", bundle: .module)
            } actions: {
                Button {
                    editor = model.makeEditor(for: nil)
                } label: {
                    Text("routines.new", bundle: .module)
                }
                .buttonStyle(.borderedProminent)
                .tint(Palette.accentFill)
                emptyWorkoutButton
            }
        } else {
            List {
                if !model.isSearching {
                    MyWeekSection(week: model.week, onChange: { changingDay = $0 }, onAutofill: onAutofill)
                    Section {
                        emptyWorkoutButton
                    }
                }
                ForEach(model.results, id: \.category) { group in
                    Section {
                        ForEach(group.routines) { row(for: $0) }
                    } header: {
                        Text(group.category.titleKey, bundle: .module)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .overlay {
                if model.isSearching && model.results.isEmpty {
                    ContentUnavailableView.search(text: model.query)
                }
            }
        }
    }

    private func row(for routine: Routine) -> some View {
        RoutineRow(
            name: routine.name,
            days: model.week.weekdays(of: routine.id),
            lastDone: model.lastDone[routine.id],
            exerciseNames: routine.exercises.compactMap { model.catalog[$0.exerciseID]?.name },
            onEdit: { editor = model.makeEditor(for: routine) },
            onStart: { onStart(routine) }
        )
        .contextMenu {
            if !routine.exercises.isEmpty {
                shareButton(for: routine)
                    .accessibilityIdentifier("routines.shareOne")
            }
        }
        .swipeActions {
            Button(role: .destructive) {
                Task { await model.remove(routine) }
            } label: {
                Label {
                    Text("common.delete", bundle: .module)
                } icon: {
                    Image(systemName: "trash")
                }
            }
        }
    }

    /// Opens the choice of what to send, with `routine` or all of My Week already chosen.
    private func shareButton(for routine: Routine?) -> some View {
        Button {
            share = model.makeShare(of: routine)
        } label: {
            Label {
                Text("share.action", bundle: .module)
            } icon: {
                Image(systemName: "square.and.arrow.up")
            }
        }
    }

    private var emptyWorkoutButton: some View {
        Button {
            onStart(nil)
        } label: {
            Text("routines.startEmpty", bundle: .module)
                .frame(minHeight: Size.minimumTapTarget)
        }
        .tint(Palette.accent)
        .accessibilityIdentifier("routines.startEmpty")
    }

    @ViewBuilder private var undoBanner: some View {
        if let change = model.undoable {
            UndoBanner(
                message: message(for: change),
                actionTitle: Text("common.undo", bundle: .module),
                onUndo: { Task { await model.undo() } },
                onDismiss: { model.dismissUndo() }
            )
            .id(change)  // A second change gets its own full undo window.
        }
    }

    private func message(for change: RoutineListModel.UndoableChange) -> Text {
        switch change {
        case .deleted: Text("routines.deleted", bundle: .module)
        case .autofilled: Text("week.autofilled", bundle: .module)
        case .planned(let weekday, _): Text("week.changed \(weekday.name(in: calendar))", bundle: .module)
        }
    }
}

private struct RoutineRow: View {
    let name: String
    let days: Set<Weekday>
    let lastDone: Date?
    let exerciseNames: [String]
    let onEdit: () -> Void
    let onStart: () -> Void

    private static let summaryLineLimit = 2
    @Environment(\.calendar) private var calendar

    var body: some View {
        HStack(spacing: Spacing.medium) {
            editButton
            startButton
        }
        .padding(.vertical, Spacing.xSmall)
    }

    private var dayNames: String {
        Weekday.ordered(in: calendar).filter(days.contains)
            .map { calendar.shortStandaloneWeekdaySymbols[$0.symbolIndex] }
            .formatted(.list(type: .and, width: .narrow))
    }

    private var editButton: some View {
        Button(action: onEdit) {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text(verbatim: name)
                    .font(.headline)
                    .foregroundStyle(Palette.primaryText)
                if !days.isEmpty {
                    Text(verbatim: dayNames)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Palette.accent)
                }
                Text(verbatim: exerciseNames.formatted(.list(type: .and)))
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(Self.summaryLineLimit)
                lastDoneLine
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("routines.edit.hint", bundle: .module))
    }

    @ViewBuilder private var lastDoneLine: some View {
        if let lastDone {
            Text("routines.lastDone \(lastDone.formatted(date: .abbreviated, time: .omitted))", bundle: .module)
                .font(.footnote)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private var startButton: some View {
        Button(action: onStart) {
            Text("routines.start", bundle: .module)
                .bold()
                .frame(minHeight: Size.minimumTapTarget)
        }
        .buttonStyle(.borderedProminent)
        .tint(Palette.accentFill)
        .accessibilityLabel(Text("routines.start.label \(name)", bundle: .module))
        .accessibilityIdentifier("routines.start")
    }
}
