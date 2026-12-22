import Charts
import DashboardViewModels
import DesignSystem
import Domain
import SwiftUI

/// Body weight entries with a trend chart, a field to log today's weight, and delete.
struct BodyWeightView: View {
    @Bindable var model: BodyWeightModel
    @State private var draft: Double?
    @FocusState private var isEntering: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                entrySection
                if model.entries.count > 1 {
                    Section { chart }
                }
                historySection
            }
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .navigationTitle(Text("dashboard.weight.title", bundle: .module))
            .toolbar { toolbar }
            .keyboardDoneButton(Text("common.done", bundle: .module)) { isEntering = false }
            .failureAlert($model.failure)
        }
    }

    private var entrySection: some View {
        Section {
            HStack(spacing: Spacing.medium) {
                TextField(value: $draft, format: WeightText.format) {
                    Text("dashboard.weight.field \(symbol)", bundle: .module)
                }
                .numberEntry(allowsDecimal: true)
                .focused($isEntering)
                .font(.setValue)
                .accessibilityIdentifier("weight.field")
                logButton
            }
        }
    }

    private var logButton: some View {
        Button {
            guard let value = draft else { return }
            Task {
                await model.add(value)
                draft = nil
                isEntering = false
            }
        } label: {
            Text("dashboard.weight.log", bundle: .module)
        }
        .buttonStyle(.borderedProminent)
        .tint(Palette.accentFill)
        .disabled(draft == nil)
        .accessibilityIdentifier("weight.log")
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

    private var chart: some View {
        Chart(model.entries) { entry in
            LineMark(
                x: .value(Text("dashboard.weight.date", bundle: .module), entry.date),
                y: .value(Text("dashboard.weight.title", bundle: .module), entry.value)
            )
            PointMark(
                x: .value(Text("dashboard.weight.date", bundle: .module), entry.date),
                y: .value(Text("dashboard.weight.title", bundle: .module), entry.value)
            )
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .foregroundStyle(Palette.accent)
        .frame(height: Size.progressChart)
        .padding(.vertical, Spacing.medium)
    }

    private var historySection: some View {
        Section {
            ForEach(model.entries) { entry in
                LabeledContent {
                    Text("dashboard.weight.value \(entry.value, format: WeightText.format) \(symbol)", bundle: .module)
                        .font(.setHint)
                } label: {
                    Text(entry.date, format: .dateTime.month().day().year())
                }
            }
            .onDelete { offsets in
                let removed = offsets.map { model.entries[$0] }
                Task {
                    for entry in removed { await model.remove(entry) }
                }
            }
        }
    }

    private var symbol: Text {
        Text(model.unit.symbolKey, bundle: .module)
    }
}
