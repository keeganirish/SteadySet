import DesignSystem
import Domain
import SettingsViewModels
import SwiftUI

/// Units, the default rest between sets, and deleting everything stored on the device.
public struct SettingsView: View {
    @Bindable private var model: SettingsModel
    @State private var isConfirmingErase = false

    /// Settings driven by `model`; the app starts over once `model.isErased` is set.
    public init(model: SettingsModel) {
        self.model = model
    }

    /// The settings form.
    public var body: some View {
        NavigationStack {
            Form {
                units
                rest
                erase
            }
            .tint(Palette.accent)
            .navigationTitle(Text("settings.title", bundle: .module))
            .failureAlert($model.failure)
            .task { await model.load() }
        }
    }

    private var units: some View {
        Section {
            Picker(selection: Binding(get: { model.unit }, set: { unit in Task { await model.setUnit(unit) } })) {
                Text("settings.units.pounds", bundle: .module).tag(WeightUnit.pounds)
                Text("settings.units.kilograms", bundle: .module).tag(WeightUnit.kilograms)
            } label: {
                Text("settings.units", bundle: .module)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("settings.units")
        } header: {
            Text("settings.units", bundle: .module)
        } footer: {
            Text("settings.units.footer", bundle: .module)
        }
    }

    private var rest: some View {
        Section {
            Stepper {
                Text("settings.rest.value \(model.rest.formatted(.time(pattern: .minuteSecond)))", bundle: .module)
                    .font(.body.monospacedDigit())
            } onIncrement: {
                Task { await model.setRest(model.rest + SettingsModel.restStep) }
            } onDecrement: {
                Task { await model.setRest(model.rest - SettingsModel.restStep) }
            }
            .accessibilityIdentifier("settings.rest")
        } footer: {
            Text("settings.rest.footer", bundle: .module)
        }
    }

    private var erase: some View {
        Section {
            Button(role: .destructive) {
                isConfirmingErase = true
            } label: {
                Text("settings.erase", bundle: .module)
            }
            .accessibilityIdentifier("settings.erase")
            .confirmationDialog(
                Text("settings.erase.title", bundle: .module),
                isPresented: $isConfirmingErase,
                titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task { await model.eraseAll() }
                } label: {
                    Text("settings.erase.confirm", bundle: .module)
                }
            } message: {
                Text("settings.erase.message", bundle: .module)
            }
        } footer: {
            Text("settings.erase.footer", bundle: .module)
        }
    }
}

extension SettingsFailure {
    var messageKey: LocalizedStringKey {
        switch self {
        case .saveFailed: "settings.error.save"
        case .eraseFailed: "settings.error.erase"
        }
    }
}

extension View {
    /// Shows `failure` as an alert and clears it when dismissed.
    func failureAlert(_ failure: Binding<SettingsFailure?>) -> some View {
        alert(
            Text("settings.error.title", bundle: .module),
            isPresented: Binding(
                get: { failure.wrappedValue != nil },
                set: { isPresented in
                    if !isPresented { failure.wrappedValue = nil }
                }
            ),
            presenting: failure.wrappedValue
        ) { _ in
            Button(role: .cancel) {
                failure.wrappedValue = nil
            } label: {
                Text("common.ok", bundle: .module)
            }
        } message: { failure in
            Text(failure.messageKey, bundle: .module)
        }
    }
}
