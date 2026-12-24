import Backup
import Domain
import Foundation
import OSLog
import Persistence

extension AppDependencies {
    private static let seedLogger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "screenshots")

    /// Fills the store from the backup file named by SCREENSHOT_SEED, for App Store screenshots.
    /// This branch is never merged, so the shipped app has no such entry point.
    func importScreenshotSeed() async {
        guard let path = ProcessInfo.processInfo.environment["SCREENSHOT_SEED"] else { return }
        let stores = BackupStores(
            profiles: preferences.profiles,
            exercises: ExerciseRepository(modelContainer: container),
            routines: RoutineRepository(modelContainer: container, now: Self.now, timeZone: .autoupdatingCurrent),
            logged: (WorkoutRepository(modelContainer: container), BodyMetricRepository(modelContainer: container))
        )
        let revisions = RevisionClock(resuming: nil, node: Self.makeID(), now: Self.now, persist: { _ in })
        do {
            let data = try Data(contentsOf: URL(fileURLWithPath: path))
            try await BackupImporter(stores: stores, revisions: revisions).importAll(from: data)
        } catch {
            Self.seedLogger.fault("Seed not imported: \(String(describing: error), privacy: .public)")
        }
    }
}
