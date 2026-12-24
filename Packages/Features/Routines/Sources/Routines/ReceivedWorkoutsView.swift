import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

/// Workouts from a friend's link, with what saving them would add. Opening it changes nothing.
public struct ReceivedWorkoutsView: View {
    @Bindable private var model: ReceivedWorkoutsModel
    @State private var suggestion: WeekArrangement?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    private let safetyPage: URL
    private let onSaved: (ReplacedWeek) -> Void

    /// A sheet for `model` that links to `safetyPage`; `onSaved` gets what undo needs and closes it.
    public init(model: ReceivedWorkoutsModel, safetyPage: URL, onSaved: @escaping (ReplacedWeek) -> Void) {
        self.model = model
        self.safetyPage = safetyPage
        self.onSaved = onSaved
    }

    /// The workouts, or why the link can't be opened.
    public var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Palette.background)
                .navigationTitle(Text("received.title", bundle: .module))
                .toolbar { closeButton }
                .navigationDestination(item: $suggestion) { ArrangeWeekView(model: model, suggestion: $0) }
        }
        .tint(Palette.accent)
        .failureAlert($model.failure)
        .task { await model.load() }
        .onChange(of: model.replaced) { _, replaced in
            if let replaced { onSaved(replaced) }
        }
    }

    private var closeButton: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button {
                dismiss()
            } label: {
                Text("common.cancel", bundle: .module)
            }
            .accessibilityIdentifier("received.close")
        }
    }

    @ViewBuilder private var content: some View {
        if let error = model.linkError {
            ContentUnavailableView {
                Label {
                    Text(error == .newerVersion ? "received.error.newer" : "received.error.unreadable", bundle: .module)
                } icon: {
                    Image(systemName: "link")
                }
            } description: {
                Text(
                    error == .newerVersion ? "received.error.newer.message" : "received.error.unreadable.message",
                    bundle: .module
                )
            }
        } else if let workouts = model.workouts {
            // Pinned buttons at the largest text sizes would cover most of the list.
            if typeSize.isAccessibilitySize {
                list(of: workouts)
            } else {
                list(of: workouts)
                    .safeAreaInset(edge: .bottom) {
                        actions
                            .padding(Spacing.large)
                            .background(.bar)
                    }
            }
        } else {
            ProgressView()
        }
    }

    private func list(of workouts: ReceivedWorkouts) -> some View {
        List {
            Group {
                Section {
                    Text("received.source", bundle: .module)
                        .foregroundStyle(Palette.primaryText)
                    Link(destination: safetyPage) {
                        Text("received.safety", bundle: .module)
                    }
                    ReceivedNotes(newExercises: workouts.newExercises, missingEquipment: model.missingEquipment)
                }
                ForEach(workouts.routines, id: \.routine.id) { received in
                    ReceivedRoutineSection(received: received, catalog: model.catalog)
                }
                if typeSize.isAccessibilitySize {
                    actions
                }
            }
            .listRowBackground(Palette.surface)
        }
        .screenBackground()
    }

    private var actions: some View {
        VStack(spacing: Spacing.small) {
            if model.ownsAll {
                Text("received.ownsAll", bundle: .module)
                    .foregroundStyle(Palette.primaryText)
                    .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
            } else {
                Button {
                    Task { await model.save() }
                } label: {
                    Text("received.save", bundle: .module)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.capsule(.primary))
                .accessibilityIdentifier("received.save")
            }
            // Side by side while both titles fit.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.small) { placementButtons }
                VStack(spacing: Spacing.small) { placementButtons }
            }
        }
    }

    private var placementButtons: some View {
        ForEach(model.placements, id: \.self) { placement in
            Button {
                suggestion = model.arrangement(for: placement)
            } label: {
                Text(placement.titleKey, bundle: .module)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.capsule(.secondary, isCompact: true))
            .accessibilityIdentifier("received.\(placement)")
        }
    }
}

extension ReceivedWorkoutsModel.Placement {
    var titleKey: LocalizedStringKey {
        switch self {
        case .add: "received.add"
        case .replace: "received.replace"
        case .startWeek: "received.startWeek"
        }
    }
}

/// What the workouts bring along or need, if anything.
private struct ReceivedNotes: View {
    let newExercises: [Exercise]
    let missingEquipment: [Equipment]

    var body: some View {
        if !newExercises.isEmpty {
            Text("received.newExercises \(newExercises.map(\.name).formatted(.list(type: .and)))", bundle: .module)
                .foregroundStyle(Palette.secondaryText)
        }
        if !missingEquipment.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text("received.missingEquipment", bundle: .module)
                ForEach(missingEquipment, id: \.self) { equipment in
                    Text(equipment.titleKey, bundle: .module)
                        .foregroundStyle(Palette.primaryText)
                }
            }
            .foregroundStyle(Palette.secondaryText)
        }
    }
}

/// One workout: its name, the friend's days, and each exercise with its sets and reps.
private struct ReceivedRoutineSection: View {
    let received: ReceivedRoutine
    let catalog: ExerciseCatalog
    @Environment(\.calendar) private var calendar

    var body: some View {
        Section {
            ForEach(received.routine.exercises) { entry in
                LabeledContent {
                    dose(of: entry)
                        .monospacedDigit()
                } label: {
                    Text(verbatim: catalog[entry.exerciseID]?.name ?? "")
                        .foregroundStyle(Palette.primaryText)
                }
            }
        } header: {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(verbatim: received.routine.name)
                    .font(.headline)
                    .foregroundStyle(Palette.primaryText)
                if !received.weekdays.isEmpty {
                    Text(verbatim: days)
                        .font(.subheadline)
                }
            }
            .textCase(nil)
        } footer: {
            if !received.isNew {
                Text("received.owned", bundle: .module)
            }
        }
    }

    private var days: String {
        Weekday.mondayFirst.filter(received.weekdays.contains)
            .map { $0.name(in: calendar) }
            .formatted(.list(type: .and))
    }

    private func dose(of entry: RoutineExercise) -> some View {
        let (sets, low, high) = (entry.targetSets, entry.repRange.lowerBound, entry.repRange.upperBound)
        return Group {
            if low == high {
                Text("received.dose \(sets) \(low)", bundle: .module)
                    .accessibilityLabel(Text("received.dose.spoken \(sets) \(low)", bundle: .module))
            } else {
                Text("received.doseRange \(sets) \(low) \(high)", bundle: .module)
                    .accessibilityLabel(Text("received.doseRange.spoken \(sets) \(low) \(high)", bundle: .module))
            }
        }
    }
}
