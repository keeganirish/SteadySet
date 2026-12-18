import Foundation

enum StoreFixture {
    private enum Byte {
        static let set: UInt8 = 1
        static let workout: UInt8 = 2
        static let exercise: UInt8 = 3
    }

    static let setID = id(Byte.set)
    static let workoutID = id(Byte.workout)
    static let exerciseID = id(Byte.exercise)
    static let revision = "000000000000001-000000000-00000000-0000-0000-0000-000000000001"

    static func id(_ last: UInt8) -> UUID {
        UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, last))
    }
}
