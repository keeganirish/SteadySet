import Testing

@testable import Domain

struct LinkBytesTests {
    @Test("Numbers and text read back as written, up to the largest a link can hold")
    func roundTrip() throws {
        let largest = 0x1F_FFFF
        var writer = ByteWriter()
        for number in [0, 127, 128, largest] { writer.append(number) }
        writer.append("Día 💪")

        var reader = ByteReader(writer.bytes)

        for number in [0, 127, 128, largest] { #expect(try reader.number() == number) }
        #expect(try reader.text() == "Día 💪")
        #expect(reader.isAtEnd)
    }

    @Test("A list longer than its limit is refused before any element is read")
    func listLimit() {
        var reader = ByteReader([3, 1, 1, 1])

        #expect(throws: WorkoutLinkError.unreadable) {
            try reader.list(upTo: 2) { reader throws(WorkoutLinkError) in
                Issue.record("Read an element")
                return try reader.number()
            }
        }
    }

    @Test("The checksum is the standard CRC-32, so the web page can compute it too")
    func standardChecksum() {
        // The check value published for CRC-32: the checksum of the digits 1 to 9.
        #expect(Checksum.bytes(for: Array("123456789".utf8)) == [0xCB, 0xF4, 0x39, 0x26])
    }
}
