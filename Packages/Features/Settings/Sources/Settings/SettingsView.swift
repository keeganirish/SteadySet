import DesignSystem
import Domain
import SettingsViewModels
import SwiftUI

/// The setup answers, units, the default rest between sets, backing up or deleting everything
/// stored on the device, and what happens to that data.
public struct SettingsView: View {
    @Bindable private var model: SettingsModel
    @State private var isConfirmingErase = false
    @State private var isChoosingBackup = false
    private let onEditTraining: () -> Void
    private let onFindPlan: () -> Void

    /// Settings driven by `model`; the app starts over once `model.isErased` is set.
    /// `onEditTraining` and `onFindPlan` open setup again at its questions or its plan.
    public init(model: SettingsModel, onEditTraining: @escaping () -> Void, onFindPlan: @escaping () -> Void) {
        self.model = model
        self.onEditTraining = onEditTraining
        self.onFindPlan = onFindPlan
    }

    /// The settings form.
    public var body: some View {
        NavigationStack {
            Form {
                training
                units
                rest
                health
                backup
                privacy
                erase
            }
            .tint(Palette.accent)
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

    private var backup: some View {
        Section {
            exportButton
            restoreButton
        } header: {
            Text("settings.backup", bundle: .module)
        } footer: {
            Text("settings.backup.footer", bundle: .module)
        }
    }

    private var exportButton: some View {
        Button {
            Task { await model.exportBackup() }
        } label: {
            Text("settings.backup.export", bundle: .module)
        }
        .accessibilityIdentifier("settings.backup.export")
        .fileExporter(
            isPresented: Binding(
                get: { model.backup != nil },
                set: { isPresented in
                    if !isPresented { model.finishBackup(failed: false) }
                }
            ),
            document: model.backup.map(BackupDocument.init),
            contentType: .json,
            defaultFilename: String(localized: "settings.backup.fileName", bundle: .module)
        ) { result in
            // Saving or cancelling already closed the sheet through the binding.
            if case .failure = result { model.finishBackup(failed: true) }
        }
    }

    private var restoreButton: some View {
        Button {
            isChoosingBackup = true
        } label: {
            Text("settings.backup.restore", bundle: .module)
        }
        .accessibilityIdentifier("settings.backup.restore")
        .fileImporter(isPresented: $isChoosingBackup, allowedContentTypes: [.json]) { result in
            Task { await model.restoreBackup(Self.contents(of: result)) }
        }
    }

    // A file picked outside the app's container can only be read inside a security scope.
    private static func contents(of result: Result<URL, any Error>) -> Data? {
        guard case .success(let url) = result else { return nil }
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        return try? Data(contentsOf: url)
    }

    private var privacy: some View {
        Section {
            NavigationLink {
                PrivacyView()
            } label: {
                Text("privacy.title", bundle: .module)
            }
            .accessibilityIdentifier("settings.privacy")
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
