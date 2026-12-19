import Domain
import Foundation
import Observation

/// The person's unit and default rest, saving to Apple Health, and exporting or erasing
/// everything stored on the device.
@MainActor
@Observable
public final class SettingsModel {
    /// Rests the default can be set to, matching validation.
    public static let restRange = RoutineExercise.restRange
    /// How far one tap moves the default rest.
    public static let restStep = RoutineExercise.restAdjustment

    /// Unit for display and input.
    public private(set) var unit = Preferences.standard.unit
    /// Rest between sets where the routine and exercise set none.
    public private(set) var rest = Preferences.standard.rest
    /// The setup answers, or `nil` if setup was skipped.
    public private(set) var training: TrainingProfile?
    /// Whether finished workouts are saved to Apple Health.
    public private(set) var savesToHealth = false
    /// Set once everything is erased, so the app can start over.
    public private(set) var isErased = false
    /// An exported file, until the person has chosen where to save it.
    public private(set) var exported: ExportedFile?
    /// Set when a backup was restored, until the screen has confirmed it.
    public var isRestored = false
    /// The last error, until the screen shows it and clears it.
    public var failure: SettingsFailure?

    private let dependencies: SettingsDependencies
    private var profile: UserProfile?

    /// Settings backed by `dependencies`.
    public init(dependencies: SettingsDependencies) {
        self.dependencies = dependencies
    }

    /// Reads the stored profile.
    public func load() async {
        do {
            profile = try await dependencies.stores.profiles.profile()
            show(profile?.preferences ?? .standard)
            savesToHealth = await dependencies.health?.isEnabled() ?? false
        } catch {
            failure = .saveFailed
        }
    }

    /// Saves `unit` as the person's unit.
    public func setUnit(_ unit: WeightUnit) async {
        await update { $0.weightUnit = unit }
    }

    /// Saves `rest`, clamped to the allowed range, as the default rest.
    public func setRest(_ rest: Duration) async {
        let clamped = min(max(rest, Self.restRange.lowerBound), Self.restRange.upperBound)
        await update { $0.defaultRest = clamped }
    }

    /// Whether this device has Apple Health, so saving to it can be offered.
    public var isHealthAvailable: Bool { dependencies.health != nil }

    /// Turns saving to Apple Health on or off. Turning it on asks for permission, and stays off
    /// with an explanation if the person doesn't allow it.
    public func setSavesToHealth(_ isOn: Bool) async {
        guard let health = dependencies.health else { return }
        let isEnabled = await health.setEnabled(isOn)
        savesToHealth = isEnabled
        if isOn && !isEnabled { failure = .healthNotAllowed }
    }

    /// Makes a file of `kind`, for the screen to offer for saving.
    public func export(_ kind: ExportedFile.Kind) async {
        let exporter = dependencies.stores.exporter
        do {
            let data =
                switch kind {
                case .backup: try await exporter.exportAll()
                case .workoutTable: try await exporter.exportWorkoutTable()
                }
            exported = ExportedFile(kind: kind, data: data)
        } catch {
            failure = .exportFailed
        }
    }

    /// Clears the exported file once the person has saved it, cancelled, or saving `failed`.
    public func finishExport(failed: Bool) {
        exported = nil
        if failed { failure = .exportFailed }
    }

    /// Restores the backup in `data`, or reports a file that couldn't be read (`nil`). Reloads
    /// afterwards and passes on the profile, since the backup may have changed the defaults.
    public func restoreBackup(_ data: Data?) async {
        guard let data else {
            failure = .restoreFailed(.unreadable)
            return
        }
        do throws(DataImportError) {
            try await dependencies.stores.importer.importAll(from: data)
            isRestored = true
        } catch {
            failure = .restoreFailed(error)
        }
        await load()
        if let profile { dependencies.didSave(profile) }
    }

    /// Permanently deletes everything stored on this device.
    public func eraseAll() async {
        do {
            try await dependencies.stores.eraser.eraseAll()
        } catch {
            failure = .eraseFailed
            return
        }
        profile = nil
        show(.standard)
        // Starting over includes the Health choice, so a later setup doesn't inherit it.
        if let health = dependencies.health { savesToHealth = await health.setEnabled(false) }
        isErased = true
    }

    private func update(_ change: (inout UserProfile) -> Void) async {
        let revision = await dependencies.revisions.next()
        // Being in Settings means setup is behind the person, even if it never saved a profile.
        var changed =
            profile
            ?? UserProfile(id: dependencies.makeID(), weightUnit: unit, hasFinishedOnboarding: true, revision: revision)
        change(&changed)
        changed.revision = revision
        do {
            try await dependencies.stores.profiles.save(changed)
        } catch {
            failure = .saveFailed
            return
        }
        profile = changed
        show(changed.preferences)
        dependencies.didSave(changed)
    }

    private func show(_ preferences: Preferences) {
        training = profile?.training
        unit = preferences.unit
        rest = preferences.rest
    }
}
