import Foundation
import OSLog
import Snapshot
import WidgetKit

/// One moment of the summary; `nil` before the app has written a snapshot.
struct SummaryEntry: TimelineEntry {
    let date: Date
    let summary: SummarySnapshot.Entry?
}

/// Turns the snapshot the app writes (ADR 0005) into a timeline: one entry now and one at each
/// following midnight, after which WidgetKit asks again.
struct SummaryProvider: TimelineProvider {
    private static let appGroupKey = "SteadySetAppGroup"
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "widgets")

    func placeholder(in context: Context) -> SummaryEntry {
        SummaryEntry(date: Date(), summary: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (SummaryEntry) -> Void) {
        let now = Date()
        completion(SummaryEntry(date: now, summary: Self.snapshot()?.entry(at: now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SummaryEntry>) -> Void) {
        let now = Date()
        guard let snapshot = Self.snapshot() else {
            completion(Timeline(entries: [SummaryEntry(date: now, summary: nil)], policy: .never))
            return
        }
        let upcoming = snapshot.entries.filter { $0.date > now }.map { SummaryEntry(date: $0.date, summary: $0) }
        let entries = [SummaryEntry(date: now, summary: snapshot.entry(at: now))] + upcoming
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private static func snapshot() -> SummarySnapshot? {
        guard
            let group = Bundle.main.object(forInfoDictionaryKey: appGroupKey) as? String,
            let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
        else { return nil }
        do {
            return try SnapshotFile(directory: directory).read()
        } catch {
            logger.error("Widget snapshot unreadable: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }
}
