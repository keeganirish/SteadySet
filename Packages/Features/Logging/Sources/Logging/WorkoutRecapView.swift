import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// The workout just saved: how long it took, what was done, and any records.
struct WorkoutRecapView: View {
    let model: WorkoutLogModel
    let recap: WorkoutRecap
    let onDone: () -> Void

    var body: some View {
        NavigationStack {
            stats
                .accessibilityIdentifier("recap")
                .navigationTitle(Text("recap.title", bundle: .module))
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(action: onDone) {
                            Text("common.done", bundle: .module)
                        }
                        .accessibilityIdentifier("recap.done")
                    }
                }
        }
    }

    private var stats: some View {
        List {
            Section {
                stat("recap.duration", icon: "timer") {
                    Text(recap.duration, format: .units(allowed: [.hours, .minutes], width: .abbreviated))
                }
                EndTimeRow(model: model, endedAt: recap.endedAt)
                stat("recap.sets", icon: "checkmark.circle") {
                    Text(recap.sets, format: .number)
                }
                stat("recap.volume", icon: "scalemass") { volume }
                if recap.records > 0 {
                    stat("recap.records", icon: "trophy.fill") {
                        Text(recap.records, format: .number)
                    }
                }
            } header: {
                if let routineName = recap.routineName {
                    Text(verbatim: routineName)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.background)
    }

    private var volume: Text {
        let amount = Text(recap.volume, format: .number.precision(.fractionLength(0)))
        return Text("recap.volume.value \(amount) \(symbol)", bundle: .module)
    }

    private var symbol: Text {
        Text(recap.unit.symbolKey, bundle: .module)
    }

    private func stat(_ titleKey: LocalizedStringKey, icon: String, value: () -> Text) -> some View {
        LabeledContent {
            value()
                .font(.setValue)
                .foregroundStyle(Palette.primaryText)
        } label: {
            Label {
                Text(titleKey, bundle: .module)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(Palette.accent)
            }
        }
    }
}
