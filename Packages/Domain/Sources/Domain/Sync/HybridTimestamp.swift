import Foundation

/// A point in a hybrid logical clock: wall-clock milliseconds, a counter for events within
/// the same millisecond, and the node that produced it as a final tie-break.
///
/// Ordering is total, so two devices merging the same pair of edits always pick the same winner.
/// See docs/adr/0001-hybrid-logical-clock-for-sync.md.
public struct HybridTimestamp: Hashable, Comparable, Sendable {
    static let maximumMilliseconds: Int64 = 999_999_999_999_999
    static let maximumCounter = 999_999_999
    private static let millisecondDigits = 15
    private static let counterDigits = 9
    private static let separator: Character = "-"
    private static let fieldCount = 3

    /// Milliseconds since 1970, taken from the physical clock or from a later remote timestamp.
    public let milliseconds: Int64
    /// Orders events that share `milliseconds`.
    public let counter: Int
    /// A random per-install identifier; it never identifies the device or the person.
    public let node: UUID

    init(milliseconds: Int64, counter: Int, node: UUID) {
        self.milliseconds = milliseconds
        self.counter = counter
        self.node = node
    }

    /// A fixed-width string whose lexicographic order matches timestamp order, so the
    /// server can compare revisions with plain text comparison.
    public var encoded: String {
        [
            Self.zeroPadded(milliseconds, to: Self.millisecondDigits),
            Self.zeroPadded(counter, to: Self.counterDigits),
            node.uuidString,
        ]
        .joined(separator: String(Self.separator))
    }

    /// Parses ``encoded``; returns `nil` for anything malformed rather than guessing.
    public init?(encoded: String) {
        let fields = encoded.split(separator: Self.separator, maxSplits: Self.fieldCount - 1)
        guard fields.count == Self.fieldCount,
            Self.isDigits(fields[0], count: Self.millisecondDigits),
            Self.isDigits(fields[1], count: Self.counterDigits),
            let milliseconds = Int64(fields[0]),
            let counter = Int(fields[1]),
            let nodeField = fields.last,
            let node = UUID(uuidString: String(nodeField)),
            node.uuidString == nodeField
        else { return nil }
        self.init(milliseconds: milliseconds, counter: counter, node: node)
    }

    /// Earlier timestamps sort first; the node only breaks exact ties.
    public static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.milliseconds, lhs.counter, lhs.node.uuidString) < (rhs.milliseconds, rhs.counter, rhs.node.uuidString)
    }

    private static func zeroPadded(_ value: some BinaryInteger, to length: Int) -> String {
        let digits = String(value)
        return String(repeating: "0", count: max(0, length - digits.count)) + digits
    }

    private static func isDigits(_ text: Substring, count: Int) -> Bool {
        text.count == count && text.allSatisfy { $0.isASCII && $0.isNumber }
    }
}
