import DesignSystem
import Domain
import PlacesViewModels
import SwiftUI

/// Names a place and says what equipment it has, or deletes it.
struct PlaceEditorView: View {
    let model: PlacesModel
    @State private var draft: PlaceDraft
    @State private var isConfirmingDelete = false
    @Environment(\.dismiss) private var dismiss
    private let original: PlaceDraft
    private let onSaved: (GymProfile) -> Void

    /// A form for `draft`; `onSaved` gets the stored place.
    init(model: PlacesModel, draft: PlaceDraft, onSaved: @escaping (GymProfile) -> Void = { _ in }) {
        self.model = model
        self.onSaved = onSaved
        original = draft
        _draft = State(initialValue: draft)
    }

    /// The stored place; `nil` while adding a new one.
    private var place: GymProfile? {
        model.places.first { $0.id == draft.id }
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        TextField(text: $draft.name, prompt: Text("placeEditor.name.prompt", bundle: .module)) {
                            Text("placeEditor.name", bundle: .module)
                        }
                        .accessibilityIdentifier("placeEditor.name")
                    }
                    equipment
                    if let place, !place.isDefault { deleteButton(for: place) }
                }
                .listRowBackground(Palette.surface)
            }
            .tint(Palette.accent)
            .screenBackground()
            .navigationTitle(title)
            .toolbar { toolbar }
        }
        .interactiveDismissDisabled(draft != original)
    }

    private var title: Text {
        place == nil
            ? Text("placeEditor.newTitle", bundle: .module) : Text("placeEditor.editTitle", bundle: .module)
    }

    private var equipment: some View {
        Section {
            ForEach(PlaceDraft.equipmentChoices, id: \.self) { item in
                Toggle(isOn: Binding(get: { draft.equipment.contains(item) }, set: { draft.setHas(item, $0) })) {
                    Text(verbatim: item.localizedName)
                }
                .accessibilityIdentifier("placeEditor.equipment.\(item.rawValue)")
            }
        } header: {
            Text("placeEditor.equipment", bundle: .module)
        } footer: {
            Text("placeEditor.equipment.footer", bundle: .module)
        }
    }

    private func deleteButton(for place: GymProfile) -> some View {
        Button(role: .destructive) {
            isConfirmingDelete = true
        } label: {
            Text("placeEditor.delete", bundle: .module)
        }
        .accessibilityIdentifier("placeEditor.delete")
        .confirmationDialog(
            Text("placeEditor.delete.title", bundle: .module),
            isPresented: $isConfirmingDelete,
            titleVisibility: .visible
        ) {
            Button(role: .destructive) {
                finish { await model.remove(place) }
            } label: {
                Text("placeEditor.delete", bundle: .module)
            }
        } message: {
            Text("placeEditor.delete.message", bundle: .module)
        }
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
                finish {
                    guard await model.save(draft) else { return false }
                    if let place { onSaved(place) }
                    return true
                }
            } label: {
                Text("common.save", bundle: .module)
            }
            .disabled(!draft.canSave)
            .accessibilityIdentifier("placeEditor.save")
        }
    }

    /// Closes the form once `change` is saved. A failed one keeps what was typed.
    private func finish(_ change: @escaping () async -> Bool) {
        Task {
            if await change() { dismiss() }
        }
    }
}
