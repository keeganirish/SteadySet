import Domain
import Foundation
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

    @Test("Undoing a new week restores each day with its place, rests the others and deletes what was added")
    func undoesReplacedWeek() throws {
        let revision = try Fixture.timestamp()
        let monday = PlannedDay(
            weekday: .monday,
            routineID: Fixture.id(1),
            gymProfileID: Fixture.id(9),
            revision: revision
        )
        let sled = Exercise(
            id: Fixture.exerciseID,
            name: "Sled Push",
            muscleGroup: .quadriceps,
            equipment: .machine,
            revision: revision
        )
        let deletedAt = Date(timeIntervalSince1970: Fixture.startSeconds)
        let replaced = ReplacedWeek(days: [monday], added: [try Fixture.routine(2)], exercises: [sled])

        let undo = replaced.undo(at: deletedAt, revision: revision)

        #expect(undo.days.filter { $0.routineID != nil } == [monday])
        #expect(Set(undo.days.map(\.weekday)) == Set(Weekday.allCases))
        #expect(undo.routines.map(\.id) == [Fixture.id(2)])
        #expect(undo.exercises.map(\.id) == [sled.id])
        #expect(undo.routines.map(\.deletedAt) + undo.exercises.map(\.deletedAt) == [deletedAt, deletedAt])
    }
}
