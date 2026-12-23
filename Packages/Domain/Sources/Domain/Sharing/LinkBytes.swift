import Foundation

/// Builds a link's bytes: numbers seven bits at a time, lowest first, and text after its length.
struct ByteWriter {
    private(set) var bytes: [UInt8] = []

    mutating func append(_ number: Int) {
        var rest = UInt(number)
        while rest > UInt(VariableLength.payload) {
            bytes.append(UInt8(truncatingIfNeeded: rest) | VariableLength.continuation)
            rest >>= VariableLength.bits
        }
        bytes.append(UInt8(rest))
    }

    mutating func append(_ text: String) {
        append(text.utf8.count)
        bytes.append(contentsOf: text.utf8)
    }
}

/// Reads what ``ByteWriter`` wrote, failing instead of trapping on any other input.
struct ByteReader {
    private var remaining: ArraySlice<UInt8>

    init(_ bytes: [UInt8]) {
        remaining = bytes[...]
    }

    var isAtEnd: Bool { remaining.isEmpty }

    mutating func number() throws(WorkoutLinkError) -> Int {
        var value = 0
        for index in 0..<VariableLength.maximumBytes {
            guard let byte = remaining.popFirst() else { throw .unreadable }
            value |= Int(byte & VariableLength.payload) << (index * VariableLength.bits)
            if byte & VariableLength.continuation == 0 { return value }
        }
        throw .unreadable
    }

    mutating func text() throws(WorkoutLinkError) -> String {
        let count = try number()
        guard count <= remaining.count, let text = String(bytes: remaining.prefix(count), encoding: .utf8)
        else { throw .unreadable }
        remaining = remaining.dropFirst(count)
        return text
    }

    /// A count, then that many elements. The count is checked first, so a link can't ask for
    /// more work than `limit` elements.
    mutating func list<Element>(
        upTo limit: Int,
        _ element: (inout Self) throws(WorkoutLinkError) -> Element
    ) throws(WorkoutLinkError) -> [Element] {
        let count = try number()
        guard count <= limit else { throw .unreadable }
        var elements: [Element] = []
        for _ in 0..<count {
            elements.append(try element(&self))
        }
        return elements
    }
}

private enum VariableLength {
    static let bits = 7
    static let payload: UInt8 = 0x7F
    static let continuation: UInt8 = 0x80
    /// 21 bits, far above any value in a link and too small to overflow when added.
    static let maximumBytes = 3
}

/// CRC-32 as used by zip and PNG, which catches a link cut short or changed in transit.
enum Checksum {
    static let byteCount = 4
    private static let reversedPolynomial: UInt32 = 0xEDB8_8320

    static func bytes(for content: [UInt8]) -> [UInt8] {
        var remainder = UInt32.max
        for byte in content {
            remainder ^= UInt32(byte)
            for _ in 0..<UInt8.bitWidth {
                remainder = remainder & 1 == 0 ? remainder >> 1 : (remainder >> 1) ^ reversedPolynomial
            }
        }
        return withUnsafeBytes(of: (~remainder).bigEndian, Array.init)
    }
}
