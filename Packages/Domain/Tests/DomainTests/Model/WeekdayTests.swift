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

    @Test(
        "The next Wednesday is today on a Wednesday, else within the week",
        arguments: [(Weekday.wednesday, 0), (.tuesday, 6)]
    )
    func nextDate(weekday: Weekday, daysAway: Int) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let wednesday = Date(timeIntervalSince1970: 1_797_422_400)  // 2026-12-16 12:00 UTC
        let expected = calendar.date(byAdding: .day, value: daysAway, to: calendar.startOfDay(for: wednesday))

        #expect(weekday.date(onOrAfter: wednesday, calendar: calendar) == expected)
    }
}
