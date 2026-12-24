import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// The routines tab: My Week, then every routine to start in one tap or edit.
public struct RoutineListView: View {
    @Bindable private var model: RoutineListModel
    @State private var editor: RoutineEditorModel?
    @State private var changingDay: Weekday?
    /// The last change to a day, and the version it leaves to review, if any.
    @State private var planning: Task<(routine: Routine, day: Date)?, Never>?
    @Environment(\.calendar) private var calendar
    @State private var share: ShareRoutinesModel?
    private let onStart: (Routine?) -> Void
    private let onSwitchPlace: (Routine, Date) -> Void
    private let onAutofill: () -> Void

    /// A list driven by `model`; `onStart` begins a workout from the chosen routine, or an
    /// empty one when given `nil`. `onSwitchPlace` offers another place for a routine on a date,
    /// and `onAutofill` opens a week filled from saved routines.
    public init(
        model: RoutineListModel,
        onStart: @escaping (Routine?) -> Void,
        onSwitchPlace: @escaping (Routine, Date) -> Void,
        onAutofill: @escaping () -> Void
    ) {
        self.model = model
        self.onStart = onStart
        self.onSwitchPlace = onSwitchPlace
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
                .sheet(item: $changingDay, onDismiss: reviewVersion) { dayPicker(for: $0) }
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
            planning = Task {
                await model.plan(routineID, on: weekday)
                return model.missingVersion(on: weekday, calendar: calendar)
            }
        }
    }

    /// Runs once the picker is gone, because two sheets can't be up at once.
    private func reviewVersion() {
        Task {
            if let missing = await planning?.value { onSwitchPlace(missing.routine, missing.day) }
            planning = nil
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
                .buttonStyle(.capsule(.primary))
                emptyWorkoutButton
            }
        } else {
            List {
                Group {
                    if !model.isSearching {
                        myWeek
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
                .listRowBackground(Palette.surface)
            }
            .screenBackground()
            .overlay {
                if model.isSearching && model.results.isEmpty {
                    ContentUnavailableView.search(text: model.query)
                }
            }
        }
    }

    private var myWeek: some View {
        MyWeekSection(
            week: model.week,
            date: { model.date(of: $0, calendar: calendar) },
            onChange: { changingDay = $0 },
            onSwitchPlace: onSwitchPlace,
            onAutofill: onAutofill
        )
    }

    private func row(for routine: Routine) -> some View {
        RoutineRow(
            name: routine.name,
            days: model.week.weekdays(of: routine.id),
            lastDone: model.lastDone[routine.id],
            exerciseNames: routine.exercises.compactMap { model.catalog[$0.exerciseID]?.name },
            variants: model.week.variants(of: routine),
            onEdit: { editor = model.makeEditor(for: $0 ?? routine) },
            onStart: { onStart(model.versionForToday(of: routine, calendar: calendar)) }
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
                message: change.message(in: calendar),
                actionTitle: Text("common.undo", bundle: .module),
                onUndo: { Task { await model.undo() } },
                onDismiss: { model.dismissUndo() }
            )
            .id(change)  // A second change gets its own full undo window.
        }
    }
}

private struct RoutineRow: View {
    let name: String
    let days: Set<Weekday>
    let lastDone: Date?
    let exerciseNames: [String]
    let variants: [(place: GymProfile, routine: Routine)]
    /// Opens the editor for the version picked, or for the routine when it has none.
    let onEdit: (Routine?) -> Void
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

    /// Opens the routine, or offers the places when each has a version of its own.
    @ViewBuilder private var editButton: some View {
        if variants.isEmpty {
            Button {
                onEdit(nil)
            } label: {
                summary
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("routines.edit.hint", bundle: .module))
        } else {
            Menu {
                ForEach(variants, id: \.place.id) { variant in
                    Button {
                        onEdit(variant.routine)
                    } label: {
                        Text("routines.edit.variant \(variant.place.name)", bundle: .module)
                    }
                }
            } label: {
                summary
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("routines.edit.variants.hint", bundle: .module))
        }
    }

    private var summary: some View {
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
            placesLine
            lastDoneLine
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(.rect)
    }

    @ViewBuilder private var placesLine: some View {
        if !variants.isEmpty {
            Label {
                Text(verbatim: variants.map(\.place.name).formatted(.list(type: .and, width: .narrow)))
            } icon: {
                Image(systemName: "mappin.and.ellipse")
            }
            .font(.footnote)
            .foregroundStyle(Palette.secondaryText)
        }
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
        }
        // One per routine, so none of them is the screen's main action.
        .buttonStyle(.capsule(.secondary))
        .accessibilityLabel(Text("routines.start.label \(name)", bundle: .module))
        .accessibilityIdentifier("routines.start")
    }
}
