import Domain
import Foundation
import Testing

enum Fixture {
    static let revision = "000000000000001-000000000-00000000-0000-0000-0000-000000000001"

    static func id(_ last: UInt8) -> UUID {
        UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, last))
    }

    static func timestamp() throws -> HybridTimestamp {
        try #require(HybridTimestamp(encoded: revision))
    }
}
