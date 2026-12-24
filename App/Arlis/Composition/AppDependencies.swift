import Backup
import DashboardViewModels
import Domain
import Foundation
import Health
import LoggingViewModels
import Onboarding
import OnboardingViewModels
import Persistence
import Places
import PlacesViewModels
import RoutinesViewModels
import SettingsViewModels
import Snapshot
import SwiftData
import WidgetKit

/// The composition root: the one place that creates stores, clocks and IDs and hands them to
/// features, so everything below it is injected and testable (C-08).
@MainActor
struct AppDependencies {
    let dashboard: DashboardDependencies
    let bodyWeight: BodyWeightDependencies
    let routines: RoutinesDependencies
    let places: PlacesDependencies
    let logging: LoggingDependencies
    let onboarding: OnboardingDependencies
    let settings: SettingsDependencies
    let widgets: WidgetSnapshots
    let routineStore: any RoutineStore
    let preferences: ProfilePreferences
    let container: ModelContainer

    nonisolated static let now: @Sendable () -> Date = { Date() }
    nonisolated static let makeID: @Sendable () -> UUID = { UUID() }

    /// Opens the store and wires every feature to it.
    static func live() throws -> Self {
        let useMemory = ProcessInfo.processInfo.arguments.contains(AppConfig.inMemoryStoreArgument)
        let container = try openStore(inMemory: useMemory)
        let defaults = UserDefaults(suiteName: AppConfig.appGroup) ?? .standard
        return wire(container: container, defaults: defaults, useMemory: useMemory)
    }

    private static func wire(container: ModelContainer, defaults: UserDefaults, useMemory: Bool) -> Self {
        let (workouts, exercises, routines) = (
            WorkoutRepository(modelContainer: container),
            ExerciseRepository(modelContainer: container),
            RoutineRepository(modelContainer: container, now: now, timeZone: .autoupdatingCurrent)
        )
        let preferences = ProfilePreferences(profiles: ProfileRepository(modelContainer: container))
        let revisions = StoredRevisions(defaults: defaults).clock()
        let widgetSources = WidgetSnapshots.Sources(workouts: workouts, routines: routines, exercises: exercises)
        let summaryStores = DashboardDependencies.Stores(workouts: workouts, routines: routines, exercises: exercises)
        // UI tests run without Health, so no permission prompt can block them.
        let health = useMemory ? nil : HealthWorkoutRecorder.live()
        return Self(
            dashboard: .live(stores: summaryStores, defaults: defaults, now: now),
            bodyWeight: .live(container: container, revisions: revisions, preferences: preferences),
            routines: .live(stores: widgetSources, revisions: revisions, preferences: preferences),
            places: .live(stores: widgetSources, profiles: preferences.profiles, revisions: revisions),
            logging: .live(
                stores: .init(workouts: workouts, exercises: exercises, routines: routines, health: health),
                revisions: revisions,
                preferences: preferences
            ),
            onboarding: .live(stores: widgetSources, profiles: preferences.profiles, revisions: revisions),
            settings: .live(container: container, preferences: preferences, revisions: revisions, health: health),
            widgets: .live(sources: widgetSources, preferences: preferences, isEnabled: !useMemory),
            routineStore: routines,
            preferences: preferences,
            container: container
        )
    }

    private static func openStore(inMemory: Bool) throws -> ModelContainer {
        try PersistentStore.makeContainer(at: inMemory ? .inMemory : .appGroup(identifier: AppConfig.appGroup))
    }
}

/// Keeps the revision clock's position across launches, so a device clock set backwards can't
/// produce revisions older than ones already stored (see ``RevisionClock``).
private struct StoredRevisions {
    private static let latestKey = "revisions.latest"

    let defaults: UserDefaults

    func clock() -> RevisionClock {
        let latest = defaults.string(forKey: Self.latestKey).flatMap(HybridTimestamp.init(encoded:))
        let defaults = SharedDefaults(defaults: defaults)
        return RevisionClock(
            resuming: latest,
            node: UUID(),
            now: { Date() },
            persist: { defaults.defaults.set($0.encoded, forKey: Self.latestKey) }
        )
    }
}

extension DashboardDependencies {
    /// The summary reads the same stores and follows the person's calendar settings as they change.
    static func live(stores: Stores, defaults: UserDefaults, now: @escaping @Sendable () -> Date) -> Self {
        Self(
            stores: stores,
            dismissedMissedDay: StoredMissedDay(defaults: defaults).dismissedDay(),
            calendar: .autoupdatingCurrent,
            now: now
        )
    }
}

extension BodyWeightDependencies {
    /// The body weight log saves to the store in the person's current unit.
    static func live(container: ModelContainer, revisions: RevisionClock, preferences: ProfilePreferences) -> Self {
        Self(
            store: BodyMetricRepository(modelContainer: container),
            revisions: revisions,
            make: (now: AppDependencies.now, id: AppDependencies.makeID),
            unit: { preferences.current.unit }
        )
    }
}

extension OnboardingDependencies {
    /// Setup saves to the app's stores and names preset routines in the person's language.
    static func live(
        stores: WidgetSnapshots.Sources,
        profiles: any ProfileStore,
        revisions: RevisionClock
    ) -> Self {
        Self(
            profiles: profiles,
            exercises: stores.exercises,
            routines: stores.routines,
            revisions: revisions,
            makeID: AppDependencies.makeID,
            dayName: { $0.localizedName }
        )
    }
}

extension RoutinesDependencies {
    /// Routines read and write the live stores and follow the person's defaults as they change.
    static func live(
        stores: WidgetSnapshots.Sources,
        revisions: RevisionClock,
        preferences: ProfilePreferences
    ) -> Self {
        Self(
            exercises: stores.exercises,
            routines: stores.routines,
            workouts: stores.workouts,
            revisions: revisions,
            now: AppDependencies.now,
            makeID: AppDependencies.makeID,
            preferences: { preferences.current },
            shareLink: SharedWorkoutLink(page: AppConfig.sharedWorkoutPage)
        )
    }
}

extension PlacesDependencies {
    /// Places read and write the live stores; the default is named in the person's language.
    static func live(
        stores: WidgetSnapshots.Sources,
        profiles: any ProfileStore,
        revisions: RevisionClock
    ) -> Self {
        Self(
            stores: .init(
                routines: stores.routines,
                exercises: stores.exercises,
                workouts: stores.workouts,
                profiles: profiles
            ),
            revisions: revisions,
            time: (AppDependencies.now, .autoupdatingCurrent),
            makeID: AppDependencies.makeID,
            defaultName: { PlacesView.defaultName(for: $0) }
        )
    }
}

extension LoggingDependencies {
    /// Logging uses the live stores, rest alerts on screen and in a Live Activity, and the
    /// person's defaults as they change.
    static func live(stores: Stores, revisions: RevisionClock, preferences: ProfilePreferences) -> Self {
        let now = AppDependencies.now
        return Self(
            stores: stores,
            revisions: revisions,
            alerts: RestAlertGroup(members: [RestLiveActivity(), NotificationRestAlerts(now: now)]),
            time: .init(now: now, timeZone: .autoupdatingCurrent, sleep: { try await Task.sleep(for: $0) }),
            makeID: AppDependencies.makeID,
            preferences: { preferences.current }
        )
    }
}

extension SettingsDependencies {
    /// Settings saves to the profile, applies changes to every feature at once, backs up or
    /// erases the whole store, and turns saving to Apple Health on or off.
    static func live(
        container: ModelContainer,
        preferences: ProfilePreferences,
        revisions: RevisionClock,
        health: (any HealthRecorder)?
    ) -> Self {
        let backupStores = BackupStores(
            profiles: preferences.profiles,
            exercises: ExerciseRepository(modelContainer: container),
            routines: RoutineRepository(
                modelContainer: container,
                now: AppDependencies.now,
                timeZone: .autoupdatingCurrent
            ),
            logged: (WorkoutRepository(modelContainer: container), BodyMetricRepository(modelContainer: container))
        )
        return Self(
            stores: SettingsStores(
                profiles: preferences.profiles,
                eraser: StoreEraser(modelContainer: container),
                exporter: BackupExporter(
                    stores: backupStores,
                    now: AppDependencies.now,
                    timeZone: .autoupdatingCurrent
                ),
                importer: BackupImporter(stores: backupStores, revisions: revisions)
            ),
            revisions: revisions,
            makeID: AppDependencies.makeID,
            didSave: { preferences.update(from: $0) },
            health: health
        )
    }
}

extension WidgetSnapshots {
    /// Snapshots in the App Group container. Off for the in-memory store UI tests use, so test
    /// data never reaches real widgets.
    static func live(sources: Sources, preferences: ProfilePreferences, isEnabled: Bool) -> Self {
        let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppConfig.appGroup)
        return Self(
            sources: sources,
            unit: { preferences.current.unit },
            file: isEnabled ? container.map(SnapshotFile.init(directory:)) : nil,
            calendar: .autoupdatingCurrent,
            now: AppDependencies.now,
            reloadWidgets: { WidgetCenter.shared.reloadAllTimelines() }
        )
    }
}

/// Keeps the missed day the person declined, so the offer doesn't return on the next launch.
private struct StoredMissedDay {
    private static let key = "dashboard.dismissedMissedDay"

    let defaults: UserDefaults

    func dismissedDay() -> DashboardDependencies.DismissedMissedDay {
        let defaults = SharedDefaults(defaults: defaults)
        return .init(
            read: { defaults.defaults.object(forKey: Self.key) as? Date },
            write: { defaults.defaults.set($0, forKey: Self.key) }
        )
    }
}

private struct SharedDefaults: @unchecked Sendable {  // SAFETY: UserDefaults is documented as thread-safe.
    let defaults: UserDefaults
}
