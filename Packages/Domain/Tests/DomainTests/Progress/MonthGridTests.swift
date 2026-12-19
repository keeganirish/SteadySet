import Domain
import Foundation
import Testing

struct MonthGridTests {
    @Test("February 2027 starts on a Monday: one blank before it in a Sunday-first week")
    func padsToFirstWeekday() throws {
        let calendar = Calendar.gregorian(firstWeekday: 1)
        let workout = try calendar.at(2027, 2, 10, hour: 18)

        let grid = try #require(MonthGrid(containing: workout, calendar: calendar, workoutDates: [workout]))

        #expect(grid.weeks.allSatisfy { $0.count == 7 })
        #expect(grid.weeks.flatMap { $0 }.compactMap { $0 }.count == 28)
        #expect(grid.weeks.first?.first == .some(nil))
        #expect(grid.weeks.first?[1]?.start == (try calendar.at(2027, 2, 1, hour: 0)))
        let marked = grid.weeks.flatMap { $0 }.compactMap { $0 }.filter(\.hasWorkout)
        #expect(marked.map(\.start) == [try calendar.at(2027, 2, 10, hour: 0)])
    }

    @Test("A Monday-first week lays February 2027 out in exactly four rows")
    func mondayFirst() throws {
        let calendar = Calendar.gregorian(firstWeekday: 2)

        let grid = try #require(
            MonthGrid(containing: try calendar.at(2027, 2, 1), calendar: calendar, workoutDates: [])
        )

        #expect(grid.weeks.count == 4)
        #expect(MonthGrid.weekdayInitials(in: calendar).first == "M")
    }

    @Test("Workouts outside the month aren't marked")
    func ignoresOtherMonths() throws {
        let calendar = Calendar.gregorian(firstWeekday: 1)
        let march = try calendar.at(2027, 3, 1)

        let grid = try #require(
            MonthGrid(containing: try calendar.at(2027, 2, 1), calendar: calendar, workoutDates: [march])
        )

        #expect(!grid.weeks.flatMap { $0 }.contains { $0?.hasWorkout == true })
    }
}
