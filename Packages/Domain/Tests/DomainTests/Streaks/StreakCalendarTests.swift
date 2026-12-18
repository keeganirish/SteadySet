import Domain
import Foundation
import Testing

struct StreakCalendarTests {
    private enum Weekday {
        static let monday = 2
    }

    private let calendar = Calendar.gregorian(firstWeekday: Weekday.monday)

    // Wednesday 16 Dec 2026. Monday weeks: 14–20 (this), 7–13, 30 Nov–6 Dec.
    private func now() throws -> Date { try calendar.at(2026, 12, 16) }

    private func weeks(_ history: StreakHistory, count: Int = 3) throws -> [StreakWeek] {
        WeeklyStreak(calendar: calendar).weeks(of: history, now: try now(), count: count)
    }

    @Test("Weeks run oldest first and start on the person's first weekday")
    func weeksInOrder() throws {
        let weeks = try weeks(StreakHistory(weeklyTarget: 1, workouts: []))

        #expect(weeks.count == 3)
        #expect(weeks.map(\.days.count) == [7, 7, 7])
        #expect(weeks.first?.days.first?.date == calendar.startOfDay(for: try calendar.at(2026, 11, 30)))
        #expect(weeks.last?.days.last?.date == calendar.startOfDay(for: try calendar.at(2026, 12, 20)))
    }

    @Test("Trained days are marked, and days after today are future")
    func marksDays() throws {
        let history = StreakHistory(weeklyTarget: 2, workouts: [try calendar.at(2026, 12, 15, hour: 19)])

        let thisWeek = try #require(try weeks(history, count: 1).first)

        #expect(thisWeek.days.map(\.trained) == [false, true, false, false, false, false, false])
        #expect(thisWeek.days.map(\.isFuture) == [false, false, false, true, true, true, true])
    }

    @Test("Past weeks are met, missed or paused; the current one is in progress until met")
    func outcomes() throws {
        let history = StreakHistory(
            weeklyTarget: 1,
            workouts: [try calendar.at(2026, 12, 8)],
            frozenWeeks: [try calendar.at(2026, 12, 1)]
        )

        #expect(try weeks(history).map(\.outcome) == [.paused, .met, .inProgress])
    }

    @Test("The current week shows as met as soon as it reaches the target")
    func currentWeekMet() throws {
        let history = StreakHistory(weeklyTarget: 1, workouts: [try calendar.at(2026, 12, 14)])

        #expect(try weeks(history, count: 2).map(\.outcome) == [.missed, .met])
    }
}
