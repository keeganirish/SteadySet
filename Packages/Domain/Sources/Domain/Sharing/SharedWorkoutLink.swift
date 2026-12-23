import Foundation

/// Turns workouts into web links and back.
///
/// The workouts sit after `#`, which browsers don't send to the server, so whoever hosts the
/// page never receives them.
public struct SharedWorkoutLink: Sendable {
    /// Longest packed part made or accepted, in characters.
    public static let maximumLength = 2_000

    private let page: URL

    /// Links to `page`, the web page people without the app see.
    public init(page: URL) {
        self.page = page
    }

    /// A link that opens `workouts`.
    public func url(for workouts: SharedWorkouts) throws(WorkoutLinkError) -> URL {
        let content = try workouts.packed()
        let packed = Data(content + Checksum.bytes(for: content)).base64URLEncodedString
        guard packed.count <= Self.maximumLength else { throw .tooLong }
        var components = URLComponents(url: page, resolvingAgainstBaseURL: true)
        components?.fragment = packed
        guard let url = components?.url else { throw .notShareable }
        return url
    }

    /// The workouts in `url`, which may come from anyone.
    public func workouts(in url: URL) throws(WorkoutLinkError) -> SharedWorkouts {
        guard isOnPage(url), let packed = url.fragment, packed.utf8.count <= Self.maximumLength,
            let data = Data(base64URLEncoded: packed), data.count > Checksum.byteCount
        else { throw .unreadable }
        let content = [UInt8](data.dropLast(Checksum.byteCount))
        guard Checksum.bytes(for: content) == [UInt8](data.suffix(Checksum.byteCount)) else { throw .unreadable }
        return try SharedWorkouts(packed: content)
    }

    private func isOnPage(_ url: URL) -> Bool {
        url.scheme?.lowercased() == page.scheme && url.host()?.lowercased() == page.host()
            && url.pathComponents == page.pathComponents
    }
}

// Base64's own `+` and `/` can end a link early when a messaging app detects it in text.
extension Data {
    var base64URLEncodedString: String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    init?(base64URLEncoded text: String) {
        let base64 = text.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        let padding = (Self.base64Group - base64.count % Self.base64Group) % Self.base64Group
        self.init(base64Encoded: base64 + String(repeating: "=", count: padding))
    }

    private static let base64Group = 4
}
