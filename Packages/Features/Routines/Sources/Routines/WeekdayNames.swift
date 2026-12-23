import Domain
import Foundation

extension Weekday {
    /// Where `Calendar` lists this day in its symbols, which start with Sunday.
    var symbolIndex: Int { rawValue - 1 }
}
