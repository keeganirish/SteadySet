import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// The workout's own note, saved when the field loses focus.
struct WorkoutNoteSection: View {
    let model: WorkoutLogModel
    @State private var text = ""
    @FocusState private var isEditing: Bool

    var body: some View {
        Section {
            TextField(text: $text, axis: .vertical) {
                Text("log.note.workout", bundle: .module)
            }
            .focused($isEditing)
            .accessibilityIdentifier("log.note.workout")
        } header: {
            Text("log.note.header", bundle: .module)
        }
        .onAppear { text = model.workout?.note ?? "" }
        .onChange(of: isEditing) { _, isNow in
            if !isNow { Task { await model.updateWorkoutNote(to: text) } }
        }
    }
}

extension View {
    /// Asks for a note on `set`, prefilled with its current note, while it isn't `nil`.
    func setNoteAlert(for set: Binding<WorkoutSet?>, model: WorkoutLogModel) -> some View {
        modifier(SetNoteAlert(set: set, model: model))
    }
}

private struct SetNoteAlert: ViewModifier {
    @Binding var set: WorkoutSet?
    let model: WorkoutLogModel
    @State private var text = ""

    func body(content: Content) -> some View {
        content
            .alert(
                Text("log.note.set", bundle: .module),
                isPresented: Binding(get: { set != nil }, set: { if !$0 { set = nil } })
            ) {
                TextField(text: $text) {
                    Text("log.note.set", bundle: .module)
                }
                Button {
                    guard let setID = set?.id else { return }
                    let note = text
                    Task { await model.updateNote(of: setID, to: note) }
                } label: {
                    Text("log.note.save", bundle: .module)
                }
                Button(role: .cancel) {
                    set = nil
                } label: {
                    Text("log.note.cancel", bundle: .module)
                }
            }
            .onChange(of: set?.id) { text = set?.note ?? "" }
    }
}
