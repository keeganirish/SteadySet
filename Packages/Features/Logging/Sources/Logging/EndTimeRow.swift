import DesignSystem
import LoggingViewModels
import SwiftUI

/// When a finished workout ended; tapping it opens the time to correct.
struct EndTimeRow: View {
    let model: WorkoutLogModel
    let endedAt: Date
    @State private var edit: EndTimeEdit?

    var body: some View {
        Button {
            Task { edit = await model.editEndTime() }
        } label: {
            LabeledContent {
                Text(endedAt, format: .dateTime.month().day().hour().minute())
                    .foregroundStyle(Palette.accent)
            } label: {
                Label {
                    Text("endTime.title", bundle: .module)
                        .foregroundStyle(Palette.primaryText)
                } icon: {
                    Image(systemName: "clock")
                        .foregroundStyle(Palette.accent)
                }
            }
        }
        .accessibilityHint(Text("endTime.hint", bundle: .module))
        .accessibilityIdentifier("endTime")
        .sheet(item: $edit) { edit in
            EndTimeEditor(edit: edit) { date in
                Task { await model.saveEndTime(date, for: edit) }
            }
        }
    }
}

private struct EndTimeEditor: View {
    let edit: EndTimeEdit
    let onSave: (Date) -> Void
    @State private var endedAt: Date
    @Environment(\.dismiss) private var dismiss

    init(edit: EndTimeEdit, onSave: @escaping (Date) -> Void) {
        self.edit = edit
        self.onSave = onSave
        _endedAt = State(initialValue: edit.endedAt)
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    DatePicker(selection: $endedAt, in: edit.range) {
                        Text("endTime.title", bundle: .module)
                    }
                }
                .listRowBackground(Palette.surface)
            }
            .tint(Palette.accent)
            .screenBackground()
            .navigationTitle(Text("endTime.edit", bundle: .module))
            .toolbar { toolbar }
        }
        .presentationDetents([.medium, .large])
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button {
                dismiss()
            } label: {
                Text("log.note.cancel", bundle: .module)
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button {
                onSave(endedAt)
                dismiss()
            } label: {
                Text("log.note.save", bundle: .module)
            }
            .accessibilityIdentifier("endTime.save")
        }
    }
}
