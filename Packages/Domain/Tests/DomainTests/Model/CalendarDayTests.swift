import Domain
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
}
