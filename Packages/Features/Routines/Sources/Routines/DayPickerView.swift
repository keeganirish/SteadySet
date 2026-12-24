import DesignSystem
import Domain
import SwiftUI

/// The routines one day of My Week can have, by category, with rest last. One tap chooses.
/// A friend's workouts, when there are any, come first.
struct DayPickerView: View {
    let dayName: String
    var received: [Routine] = []
    let choices: [(category: RoutineCategory, routines: [Routine])]
    let current: UUID?
    let onPick: (UUID?) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            list
                .screenBackground()
                .navigationTitle(Text(verbatim: dayName))
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text("common.cancel", bundle: .module)
                        }
                    }
                }
        }
        .tint(Palette.accent)
        .presentationDetents([.medium, .large])
    }

    private var list: some View {
        List {
            Group {
                if !received.isEmpty {
                    section("received.title", routines: received)
                }
                ForEach(choices, id: \.category) { group in
                    section(group.category.titleKey, routines: group.routines)
                }
                Section {
                    row(Text("week.rest", bundle: .module), picks: nil)
                        .accessibilityIdentifier("dayPicker.rest")
                }
            }
            .listRowBackground(Palette.surface)
        }
    }

    private func section(_ title: LocalizedStringKey, routines: [Routine]) -> some View {
        Section {
            ForEach(routines) { routine in
                row(Text(verbatim: routine.name), picks: routine.id)
                    .accessibilityIdentifier("dayPicker.routine")
            }
        } header: {
            Text(title, bundle: .module)
        }
    }

    private func row(_ title: Text, picks routineID: UUID?) -> some View {
        Button {
            onPick(routineID)
            dismiss()
        } label: {
            HStack(spacing: Spacing.small) {
                title
                    .foregroundStyle(Palette.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if routineID == current {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Palette.accent)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: Size.minimumTapTarget)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(routineID == current ? .isSelected : [])
    }
}
