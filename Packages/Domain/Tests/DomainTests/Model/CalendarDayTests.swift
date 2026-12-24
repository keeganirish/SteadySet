import Domain
import Foundation
import Testing

struct CalendarDayTests {
    @Test("A date reads back as written")
    func readsDate() {
        #expect(CalendarDay(encoded: "2028-02-29")?.encoded == "2028-02-29")
    }

    @Test(
        "Text that isn't one exact date is rejected",
        arguments: ["", "2026-13-01", "2027-02-29", "2026-1-5", "2026-12-23T10:00:00Z"]
    )
    func rejectsOtherText(text: String) {
        #expect(CalendarDay(encoded: text) == nil)
    }

    @Test("A moment belongs to the date where the person is, written in the Gregorian calendar")
    func containsMoment() throws {
        let moment = Date(timeIntervalSince1970: 1_798_070_400)  // 2026-12-24 00:00 UTC
        for (offset, day) in [(0, "2026-12-24"), (-18_000, "2026-12-23")] {
            var calendar = Calendar(identifier: .buddhist)
            calendar.timeZone = try #require(TimeZone(secondsFromGMT: offset))

            #expect(CalendarDay(containing: moment, in: calendar).encoded == day)
        }
    }
}
