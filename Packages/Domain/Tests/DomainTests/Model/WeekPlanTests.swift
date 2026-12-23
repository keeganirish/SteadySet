import Domain
import Testing

struct WeekPlanTests {
    @Test("One routine can cover several days, and a routine that is only saved covers none")
    func daysOfRoutine() throws {
        let (fullBody, arms) = (try Fixture.routine(1), try Fixture.routine(2))
        let week = try Fixture.week([(fullBody, [.monday, .friday]), (arms, [])])

        #expect(week.weekdays(of: fullBody.id) == [.monday, .friday])
        #expect(week.weekdays(of: arms.id).isEmpty)
        #expect(week.workoutDays == [.monday, .friday])
    }

    @Test("A day whose routine was deleted is a rest day")
    func deletedRoutine() throws {
        let day = PlannedDay(weekday: .monday, routineID: Fixture.id(1), revision: try Fixture.timestamp())

        #expect(WeekPlan(routines: [try Fixture.routine(2)], days: [day]).workoutDays.isEmpty)
    }

    @Test("Replacing the week covers every weekday, so days left out become rest")
    func replacesWeek() throws {
        let days = PlannedDay.week([.tuesday: Fixture.id(1)], revision: try Fixture.timestamp())

        #expect(Set(days.map(\.weekday)) == Set(Weekday.allCases))
        #expect(days.filter { $0.routineID != nil }.map(\.weekday) == [.tuesday])
    }
}
