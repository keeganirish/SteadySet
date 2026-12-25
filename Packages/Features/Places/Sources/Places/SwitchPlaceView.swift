import DesignSystem
import Domain
import PlacesViewModels
import SwiftUI

/// Moves a day to another place: where, for which days, and what replaces the exercises that
/// place has no equipment for.
public struct SwitchPlaceView: View {
    @State private var model: SwitchPlaceModel
    @State private var places: PlacesModel
    @State private var draft: PlaceDraft?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.calendar) private var calendar
    private let onSwitched: (Routine) -> Void

    /// A switch for `routine` on the date containing `day`. `onSwitched` gets the routine or
    /// version to train that day once the switch is saved.
    public init(
        _ routine: Routine,
        on day: Date,
        dependencies: PlacesDependencies,
        onSwitched: @escaping (Routine) -> Void
    ) {
        _model = State(initialValue: SwitchPlaceModel(routine, on: day, dependencies: dependencies))
        _places = State(initialValue: PlacesModel(dependencies: dependencies))
        self.onSwitched = onSwitched
    }

    /// The form, or why the day can't be switched.
    public var body: some View {
        NavigationStack {
            content
                .tint(Palette.accent)
                .screenBackground()
                .navigationTitle(Text("switchPlace.title", bundle: .module))
                .toolbar { toolbar }
                .sheet(item: $draft) { draft in
                    PlaceEditorView(model: places, draft: draft) { place in
                        Task { await choose(new: place) }
                    }
                }
                .failureAlert($model.failure)
                .task { await load() }
        }
    }

    @ViewBuilder private var content: some View {
        if model.isTooLate {
            ContentUnavailableView {
                Label {
                    Text("switchPlace.tooLate.title", bundle: .module)
                } icon: {
                    Image(systemName: "mappin.and.ellipse")
                }
            } description: {
                Text("switchPlace.tooLate.message", bundle: .module)
            }
        } else {
            Form {
                Group {
                    placeSection
                    if model.spans.count > 1 { spanSection }
                    ForEach($model.versions, id: \.original.id) { $version in
                        VersionReviewSection(version: $version, catalog: model.catalog)
                    }
                }
                .listRowBackground(Palette.surface)
            }
        }
    }

    private var placeSection: some View {
        Section {
            ForEach(model.places) { row(for: $0) }
            Button {
                draft = places.makeDraft(for: nil)
            } label: {
                Text("places.add", bundle: .module)
            }
            .accessibilityIdentifier("switchPlace.add")
        }
    }

    private func row(for place: GymProfile) -> some View {
        Button {
            model.choose(place.id)
        } label: {
            LabeledContent {
                if place.id == model.placeID {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Palette.accent)
                        .accessibilityHidden(true)
                }
            } label: {
                Text(verbatim: place.name)
                    .foregroundStyle(Palette.primaryText)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(place.id == model.placeID ? .isSelected : [])
        .accessibilityIdentifier("switchPlace.place")
    }

    private var spanSection: some View {
        Section {
            Picker(selection: Binding(get: { model.span }, set: { model.choose($0) })) {
                ForEach(model.spans, id: \.self) { span in
                    title(of: span).tag(span)
                }
            } label: {
                Text("switchPlace.span", bundle: .module)
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } header: {
            Text("switchPlace.span", bundle: .module)
        }
    }

    private func title(of span: SwitchPlaceModel.Span) -> Text {
        switch span {
        case .day: Text("switchPlace.span.day \(formatted(.dateTime.weekday(.wide).month().day()))", bundle: .module)
        case .restOfWeek: Text("switchPlace.span.week", bundle: .module)
        case .everyWeek: Text("switchPlace.span.always \(formatted(.dateTime.weekday(.wide)))", bundle: .module)
        }
    }

    private func formatted(_ style: Date.FormatStyle) -> String {
        var style = style
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        return model.day.formatted(style)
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
                Task { await save() }
            } label: {
                Text("switchPlace.save", bundle: .module)
            }
            .disabled(!model.canSave)
            .accessibilityIdentifier("switchPlace.save")
        }
    }

    private func load() async {
        await places.load()
        await model.load()
    }

    private func choose(new place: GymProfile) async {
        await model.load()
        model.choose(place.id)
    }

    private func save() async {
        guard let routine = await model.save() else { return }
        onSwitched(routine)
        dismiss()
    }
}

/// What replaces each exercise the place has no equipment for, for the person to change or accept.
private struct VersionReviewSection: View {
    @Binding var version: PlaceVersion
    let catalog: ExerciseCatalog

    var body: some View {
        Section {
            ForEach($version.replacements) { $replacement in
                Picker(selection: $replacement.choice) {
                    ForEach(replacement.options) { exercise in
                        Text(verbatim: exercise.name).tag(UUID?.some(exercise.id))
                    }
                    Text("switchPlace.leaveOut", bundle: .module).tag(UUID?.none)
                } label: {
                    Text(verbatim: catalog[replacement.entry.exerciseID]?.name ?? "")
                }
                .accessibilityIdentifier("switchPlace.replacement")
            }
        } header: {
            Text(verbatim: version.original.name)
        } footer: {
            if version.hasExercises {
                Text("switchPlace.review \(version.place.name)", bundle: .module)
            } else {
                Text("switchPlace.empty \(version.place.name)", bundle: .module)
            }
        }
    }
}
