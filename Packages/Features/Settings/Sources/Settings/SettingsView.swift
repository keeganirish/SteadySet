import DesignSystem
import Domain
import SettingsViewModels
import SwiftUI

/// The setup answers, units, the default rest between sets, light or dark appearance, backing up or deleting everything
/// stored on the device, what happens to that data, and where to get help.
public struct SettingsView: View {
    @Bindable private var model: SettingsModel
    @Binding private var appearance: Appearance
    @State private var isConfirmingErase = false
    private let links: SettingsLinks
    private let onEditTraining: () -> Void
    private let onFindPlan: () -> Void
    private let onOpenPlaces: () -> Void

    /// Settings driven by `model`; the app starts over once `model.isErased` is set, and
    /// applies and stores `appearance`.
    /// `onEditTraining` and `onFindPlan` open setup again at its questions or its plan;
    /// `onOpenPlaces` opens the places the person trains.
    public init(
        model: SettingsModel,
        appearance: Binding<Appearance>,
        links: SettingsLinks,
        onEditTraining: @escaping () -> Void,
        onFindPlan: @escaping () -> Void,
        onOpenPlaces: @escaping () -> Void
    ) {
        self.model = model
        _appearance = appearance
        self.links = links
        self.onEditTraining = onEditTraining
        self.onFindPlan = onFindPlan
        self.onOpenPlaces = onOpenPlaces
    }

    /// The settings form.
    public var body: some View {
        NavigationStack {
            Form {
                Group {
                    training
                    units
                    rest
                    appearancePicker
                    health
                    BackupSection(model: model)
                    about
                    erase
                }
                .listRowBackground(Palette.surface)
            }
            .tint(Palette.accent)
            .screenBackground()
            .navigationTitle(Text("settings.title", bundle: .module))
            .failureAlert($model.failure)
            .restoredAlert(isPresented: $model.isRestored)
            .task { await model.load() }
        }
    }

    private var training: some View {
        Section {
            Button(action: onEditTraining) {
                LabeledContent {
                    trainingSummary
                } label: {
                    Text("settings.training.profile", bundle: .module)
                        .foregroundStyle(Palette.primaryText)
                }
            }
            .accessibilityIdentifier("settings.training.profile")
            Button(action: onFindPlan) {
                Text("settings.training.findPlan", bundle: .module)
            }
            .accessibilityIdentifier("settings.training.findPlan")
            Button(action: onOpenPlaces) {
                Text("settings.places", bundle: .module)
            }
            .accessibilityIdentifier("settings.places")
        } header: {
            Text("settings.training", bundle: .module)
        } footer: {
            Text("settings.training.footer", bundle: .module)
        }
    }

    @ViewBuilder private var trainingSummary: some View {
        if let training = model.training {
            Text("settings.training.summary \(training.weekdays.count)", bundle: .module)
        } else {
            Text("settings.training.none", bundle: .module)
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

    private var appearancePicker: some View {
        Section {
            Picker(selection: $appearance) {
                ForEach(Appearance.allCases, id: \.self) { option in
                    Text(option.titleKey, bundle: .module)
                }
            } label: {
                Text("settings.appearance", bundle: .module)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("settings.appearance")
        } header: {
            Text("settings.appearance", bundle: .module)
        } footer: {
            Text("settings.appearance.footer", bundle: .module)
        }
    }

    @ViewBuilder private var health: some View {
        if model.isHealthAvailable {
            Section {
                Toggle(
                    isOn: Binding {
                        model.savesToHealth
                    } set: { isOn in
                        Task { await model.setSavesToHealth(isOn) }
                    }
                ) {
                    Text("settings.health.save", bundle: .module)
                }
                .accessibilityIdentifier("settings.health")
            } header: {
                Text("settings.health", bundle: .module)
            } footer: {
                Text("settings.health.footer", bundle: .module)
            }
        }
    }

    private var about: some View {
        Section {
            NavigationLink {
                PrivacyView(policy: links.privacyPolicy)
            } label: {
                Text("privacy.title", bundle: .module)
            }
            .accessibilityIdentifier("settings.privacy")
            Link(destination: links.safety) {
                Text("settings.safety", bundle: .module)
            }
            .accessibilityIdentifier("settings.safety")
            Link(destination: links.support) {
                Text("settings.support", bundle: .module)
            }
            .accessibilityIdentifier("settings.support")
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

extension View {
    /// Confirms a restore, since the screens behind the alert reload without other notice.
    func restoredAlert(isPresented: Binding<Bool>) -> some View {
        alert(Text("settings.backup.restored.title", bundle: .module), isPresented: isPresented) {
            Button(role: .cancel) {
                isPresented.wrappedValue = false
            } label: {
                Text("common.ok", bundle: .module)
            }
        } message: {
            Text("settings.backup.restored.message", bundle: .module)
        }
    }
}

extension SettingsFailure {
    var messageKey: LocalizedStringKey {
        switch self {
        case .saveFailed: "settings.error.save"
        case .eraseFailed: "settings.error.erase"
        case .exportFailed: "settings.error.export"
        case .restoreFailed(.unreadable): "settings.error.restore.unreadable"
        case .restoreFailed(.newerVersion): "settings.error.restore.newer"
        case .restoreFailed(.saveFailed): "settings.error.restore.save"
        case .healthNotAllowed: "settings.error.health"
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
