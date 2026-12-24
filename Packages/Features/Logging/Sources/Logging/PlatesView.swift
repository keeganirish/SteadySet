import DesignSystem
import Domain
import SwiftUI

/// A set's weight to load, identified by the set so reopening another set replaces the sheet.
struct PlateTarget: Identifiable {
    let id: UUID
    let weight: Weight
    let unit: WeightUnit
}

/// The plates to put on each side of the bar for one set's weight.
struct PlatesView: View {
    let target: PlateTarget
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Group {
                    if let load = PlateLoad(target: target.weight, unit: target.unit) {
                        rows(for: load)
                    } else {
                        Text("plates.tooLight \(amount(PlateLoad.bar(in: target.unit))) \(symbol)", bundle: .module)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
                .listRowBackground(Palette.surface)
            }
            .accessibilityIdentifier("plates")
            .screenBackground()
            .navigationTitle(title)
            .toolbar { toolbar }
        }
        .presentationDetents([.medium, .large])
    }

    @ToolbarContentBuilder private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button {
                dismiss()
            } label: {
                Text("common.done", bundle: .module)
            }
        }
    }

    @ViewBuilder private func rows(for load: PlateLoad) -> some View {
        Section {
            ForEach(load.perSide, id: \.size) { plates in
                HStack {
                    Text("plates.size \(amount(plates.size)) \(symbol)", bundle: .module)
                        .font(.setValue)
                    Spacer()
                    Text("plates.count \(plates.count)", bundle: .module)
                        .foregroundStyle(Palette.secondaryText)
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text("plates.perSide", bundle: .module)
        } footer: {
            VStack(alignment: .leading, spacing: Spacing.xSmall) {
                Text("plates.bar \(amount(load.bar)) \(symbol)", bundle: .module)
                if load.shortfall > 0 {
                    Text("plates.shortfall \(amount(load.shortfall)) \(symbol)", bundle: .module)
                }
            }
        }
    }

    private var title: Text {
        Text("plates.title \(amount(target.weight.value(in: target.unit))) \(symbol)", bundle: .module)
    }

    private var symbol: Text {
        Text(target.unit.symbolKey, bundle: .module)
    }

    private func amount(_ value: Double) -> Text {
        Text(value, format: WeightText.format)
    }
}
