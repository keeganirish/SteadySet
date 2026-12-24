import Foundation

/// Turns workouts into web links and back.
///
/// The workouts sit after `#`, which browsers don't send to the server, so whoever hosts the
/// page never receives them.
public struct SharedWorkoutLink: Sendable {
    /// Longest packed part made or accepted, in characters. Links this long were sent and opened in Messages.
    public static let maximumLength = 1_900

    private let page: URL

    /// Links to `page`, the web page people without the app see.
    public init(page: URL) {
        self.page = page
    }

    /// A link that opens `workouts`.
    public func url(for workouts: SharedWorkouts) throws(WorkoutLinkError) -> URL {
        let content = try workouts.packed()
        let packed = Data(content + Checksum.bytes(for: content)).base64URLEncodedString.withLinkBreaks
        guard packed.count <= Self.maximumLength else { throw .tooLong }
        var components = URLComponents(url: page, resolvingAgainstBaseURL: true)
        components?.fragment = packed
        guard let url = components?.url else { throw .notShareable }
        return url
    }

    /// The workouts in `url`, which may come from anyone.
    public func workouts(in url: URL) throws(WorkoutLinkError) -> SharedWorkouts {
        guard isOnPage(url), let packed = url.fragment, packed.utf8.count <= Self.maximumLength,
            let text = packed.withoutLinkBreaks, let data = Data(base64URLEncoded: text),
            data.count > Checksum.byteCount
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

// Messages cuts a link at `#` when about 300 characters follow without a dash (ADR 0010).
extension String {
    private static let linkBreak: Character = "-"
    private static let linkBreakInterval = 64

    /// This text with a dash after every 64 characters that more text follows.
    var withLinkBreaks: String {
        enumerated().reduce(into: "") { text, next in
            if next.offset > 0, next.offset.isMultiple(of: Self.linkBreakInterval) { text.append(Self.linkBreak) }
            text.append(next.element)
        }
    }

    /// The text before `withLinkBreaks`, or `nil` when a dash is missing. Base64url uses dashes too, so
    /// only their position tells them apart.
    var withoutLinkBreaks: String? {
        var text = ""
        for (offset, character) in enumerated() {
            if offset % (Self.linkBreakInterval + 1) < Self.linkBreakInterval {
                text.append(character)
            } else if character != Self.linkBreak {
                return nil
            }
        }
        return text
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
