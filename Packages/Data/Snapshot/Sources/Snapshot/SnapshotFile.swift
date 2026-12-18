import Foundation

/// Reads and writes the snapshot as a file in the App Group container the app and its widgets
/// share. Written atomically, so a widget never reads half a file.
public struct SnapshotFile: Sendable {
    private static let fileName = "summary-snapshot.json"

    private let url: URL

    /// The snapshot file inside `directory`.
    public init(directory: URL) {
        url = directory.appending(path: Self.fileName, directoryHint: .notDirectory)
    }

    /// Replaces the stored snapshot.
    public func write(_ snapshot: SummarySnapshot) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        // Lock Screen widgets read it while the phone is locked, so it can't use full protection.
        let options: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
        try encoder.encode(snapshot).write(to: url, options: options)
    }

    /// The stored snapshot; `nil` before the app has written one.
    public func read() throws -> SummarySnapshot? {
        guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(SummarySnapshot.self, from: Data(contentsOf: url))
    }
}
