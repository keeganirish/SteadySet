import Domain
import Foundation
import Testing

struct WeekdayTests {
    @Test("Days run in the order the person's calendar starts its week")
    func ordered() {
        #expect(Weekday.ordered(in: .gregorian(firstWeekday: 1)) == Weekday.allCases)
        #expect(
            Weekday.ordered(in: .gregorian(firstWeekday: 2))
                == [.monday, .tuesday, .wednesday, .thursday, .friday, .saturday, .sunday]
        )
    }
}
