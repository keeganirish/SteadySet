import Domain
import Foundation
import Observation

/// The person's unit and default rest, and exporting or erasing everything stored on the device.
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
    /// Set once everything is erased, so the app can start over.
    public private(set) var isErased = false
    /// A backup file's contents, until the person has chosen where to save it.
    public private(set) var backup: Data?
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

    /// Makes a backup of everything stored, for the screen to offer as a file.
    public func exportBackup() async {
        do {
            backup = try await dependencies.stores.exporter.exportAll()
        } catch {
            failure = .exportFailed
        }
    }

    /// Clears the backup once the person has saved it, cancelled, or saving `failed`.
    public func finishBackup(failed: Bool) {
        backup = nil
        if failed { failure = .exportFailed }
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
