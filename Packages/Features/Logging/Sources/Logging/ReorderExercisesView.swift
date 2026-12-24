import DesignSystem
import LoggingViewModels
import SwiftUI

/// The workout's exercises by name, dragged into a new order.
struct ReorderExercisesView: View {
    let model: WorkoutLogModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            list
                .screenBackground()
                .navigationTitle(Text("log.reorder", bundle: .module))
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text("common.done", bundle: .module)
                        }
                    }
                }
                .accessibilityIdentifier("log.reorder.list")
        }
    }

    private var list: some View {
        List {
            Group {
                ForEach(model.setList.exercises) { group in
                    Label {
                        Text(verbatim: model.name(of: group.exerciseID))
                    } icon: {
                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
                .onMove { source, destination in
                    Task { await model.moveExercises(from: source, to: destination) }
                }
            }
            .listRowBackground(Palette.surface)
        }
    }
}
