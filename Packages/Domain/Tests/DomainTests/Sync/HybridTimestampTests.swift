import Domain
import Foundation
import Testing

struct HybridTimestampTests {
    private static let node = "00000000-0000-0000-0000-000000000001"

    @Test("Encoding round-trips")
    func encodingRoundTrips() throws {
        let encoded = "001797000000000-000000042-\(Self.node)"

        let timestamp = try #require(HybridTimestamp(encoded: encoded))

        #expect(timestamp.encoded == encoded)
        #expect(timestamp.counter == 42)
    }

    @Test(
        "Text order of encodings matches timestamp order, so the server can compare them as strings",
        arguments: [
            ("000000000000999-000000000-\(node)", "000000000001000-000000000-\(node)"),
            ("000000000001000-000000009-\(node)", "000000000001000-000000010-\(node)"),
            ("000000000001000-000000000-\(node)", "000000000001000-000000000-00000000-0000-0000-0000-000000000002"),
        ]
    )
    func textOrderMatchesTimestampOrder(earlier: String, later: String) throws {
        let earlierTimestamp = try #require(HybridTimestamp(encoded: earlier))
        let laterTimestamp = try #require(HybridTimestamp(encoded: later))

        #expect(earlierTimestamp < laterTimestamp)
        #expect(earlier < later)
    }

    @Test(
        "Malformed encodings are rejected",
        arguments: [
            "",
            "001797000000000-000000042",
            "1797000000000-000000042-\(node)",
            "001797000000000-42-\(node)",
            "00179700000000a-000000042-\(node)",
            "001797000000000-+00000042-\(node)",
            "001797000000000-000000042-not-a-uuid",
            "001797000000000-000000042-\(node.lowercased().replacingOccurrences(of: "1", with: "a"))",
        ]
    )
    func rejectsMalformed(encoded: String) {
        #expect(HybridTimestamp(encoded: encoded) == nil)
    }
}
