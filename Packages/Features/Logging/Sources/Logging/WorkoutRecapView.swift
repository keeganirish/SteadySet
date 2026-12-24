import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// The workout just saved: how long it took, what was done, and any records.
struct WorkoutRecapView: View {
    let model: WorkoutLogModel
    let recap: WorkoutRecap
    let onDone: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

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
                panel
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Palette.panel)
            }
            Section {
                EndTimeRow(model: model, endedAt: recap.endedAt)
                    .listRowBackground(Palette.surface)
            }
        }
        .screenBackground()
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: Spacing.large) {
            headline
            layout {
                // A workout without weights leads with its time, so it isn't repeated here.
                if recap.volume > 0 { stat("recap.duration", value: duration) }
                stat("recap.sets", value: Text(recap.sets, format: .number))
                if recap.records > 0 {
                    stat("recap.records", value: Text(recap.records, format: .number), icon: "trophy.fill")
                }
            }
        }
        .foregroundStyle(Palette.panelText)
        .padding(Spacing.xLarge)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Side by side, or stacked at accessibility text sizes, where three figures don't fit a row.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.medium))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Spacing.medium))
    }

    private var headline: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            if let routineName = recap.routineName {
                Text(verbatim: routineName)
                    .font(.headline)
            }
            (recap.volume > 0 ? volume : duration)
                .font(.recapValue)
            Text(recap.volume > 0 ? "recap.volume" : "recap.duration", bundle: .module)
                .font(.subheadline)
                .foregroundStyle(Palette.panelSecondaryText)
        }
        .accessibilityElement(children: .combine)
    }

    private var duration: Text {
        Text(recap.duration, format: .units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    private var volume: Text {
        let amount = Text(recap.volume, format: .number.precision(.fractionLength(0)))
        return Text("recap.volume.value \(amount) \(symbol)", bundle: .module)
    }

    private var symbol: Text {
        Text(recap.unit.symbolKey, bundle: .module)
    }

    private func stat(_ titleKey: LocalizedStringKey, value: Text, icon: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            HStack(spacing: Spacing.xSmall) {
                value
                    .font(.setValue)
                if let icon {
                    Image(systemName: icon)
                        .font(.footnote)
                        .accessibilityHidden(true)
                }
            }
            Text(titleKey, bundle: .module)
                .font(.footnote)
                .foregroundStyle(Palette.panelSecondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
