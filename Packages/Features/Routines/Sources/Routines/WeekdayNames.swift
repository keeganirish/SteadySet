import Domain
import Foundation

extension Weekday {
    /// Where `Calendar` lists this day in its symbols, which start with Sunday.
    var symbolIndex: Int { rawValue - 1 }

    /// The day's full name in the person's language.
    func name(in calendar: Calendar) -> String {
        calendar.standaloneWeekdaySymbols[symbolIndex]
    }
}
