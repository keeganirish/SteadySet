import DesignSystem
import Domain
import PlacesViewModels
import SwiftUI

/// The places the person trains, each a button that opens its name and equipment.
public struct PlacesView: View {
    @State private var model: PlacesModel
    @State private var draft: PlaceDraft?
    @Environment(\.dismiss) private var dismiss

    /// The list, kept for the life of its sheet.
    public init(dependencies: PlacesDependencies) {
        _model = State(initialValue: PlacesModel(dependencies: dependencies))
    }

    /// The default place first, then the others by name.
    public var body: some View {
        NavigationStack {
            List {
                Group {
                    Section {
                        ForEach(model.places) { row(for: $0) }
                        addButton
                    } footer: {
                        Text("places.footer", bundle: .module)
                    }
                }
                .listRowBackground(Palette.surface)
            }
            .tint(Palette.accent)
            .screenBackground()
            .navigationTitle(Text("places.title", bundle: .module))
            .toolbar { toolbar }
            .sheet(item: $draft) { draft in
                PlaceEditorView(model: model, draft: draft)
            }
            .failureAlert($model.failure)
            .task { await model.load() }
        }
    }

    /// What the default place is called until the person renames it.
    nonisolated public static func defaultName(for training: TrainingProfile?) -> String {
        training.map { $0.tier == .fullGym } ?? true
            ? String(localized: "places.default.gym", bundle: .module)
            : String(localized: "places.default.home", bundle: .module)
    }

    private func row(for place: GymProfile) -> some View {
        Button {
            draft = model.makeDraft(for: place)
        } label: {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                LabeledContent {
                    if place.isDefault { Text("places.default", bundle: .module) }
                } label: {
                    Text(verbatim: place.name)
                        .font(.headline)
                        .foregroundStyle(Palette.primaryText)
                }
                equipmentSummary(of: place)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("places.edit.hint", bundle: .module))
        .accessibilityIdentifier("places.row")
    }

    private func equipmentSummary(of place: GymProfile) -> Text {
        let names = PlaceDraft.equipmentChoices.filter(place.equipment.contains).map(\.localizedName)
        return names.isEmpty
            ? Text("places.equipment.none", bundle: .module)
            : Text(verbatim: names.formatted(.list(type: .and)))
    }

    private var addButton: some View {
        Button {
            draft = model.makeDraft(for: nil)
        } label: {
            Label {
                Text("places.add", bundle: .module)
            } icon: {
                Image(systemName: "plus.circle.fill")
            }
        }
        .accessibilityIdentifier("places.add")
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button {
                dismiss()
            } label: {
                Text("common.done", bundle: .module)
            }
            .accessibilityIdentifier("places.done")
        }
    }
}
