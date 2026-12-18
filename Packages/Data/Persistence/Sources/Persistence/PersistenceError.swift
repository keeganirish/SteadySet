import Domain
import Foundation

/// Why a read or write against the local store failed.
public enum PersistenceError: Error, Equatable, Sendable {
    /// A stored row holds a value the current code can't read; the row is left untouched.
    case corruptRecord(id: UUID)
    /// The value broke a domain rule and was not saved.
    case invalid(ValidationError)
    /// SwiftData refused the fetch or save.
    case storeFailed
}

/// Reads typed values out of plain columns, treating anything unreadable as corruption
/// rather than substituting a default the person never chose.
enum Column {
    static func decode<Value: RawRepresentable<String>>(
        _ raw: String,
        as type: Value.Type,
        record id: UUID
    ) throws(PersistenceError) -> Value {
        guard let value = Value(rawValue: raw) else { throw .corruptRecord(id: id) }
        return value
    }

    static func decodeIfPresent<Value: RawRepresentable<String>>(
        _ raw: String?,
        as type: Value.Type,
        record id: UUID
    ) throws(PersistenceError) -> Value? {
        guard let raw else { return nil }
        return try decode(raw, as: type, record: id)
    }

    static func revision(_ encoded: String, record id: UUID) throws(PersistenceError) -> HybridTimestamp {
        guard let revision = HybridTimestamp(encoded: encoded) else { throw .corruptRecord(id: id) }
        return revision
    }

    static func weight(_ grams: Int, record id: UUID) throws(PersistenceError) -> Weight {
        guard let weight = Weight(grams: grams) else { throw .corruptRecord(id: id) }
        return weight
    }
}

extension Duration {
    var wholeSeconds: Int { Int(components.seconds) }
}
