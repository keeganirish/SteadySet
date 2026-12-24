import Domain
import Foundation
import Testing

struct WeekPlacementTests {
    private static let own = Fixture.id(100)
    private let revision: HybridTimestamp

    init() throws {
        revision = try Fixture.timestamp()
    }

    @Test("The same number of days keeps the person's days and the friend's order")
    func sameCount() {
        let placement = place(on: [.tuesday, .thursday, .saturday], replacing: [.monday, .wednesday, .friday])

        #expect(placement.days == week([.monday: 1, .wednesday: 2, .friday: 3]))
        #expect(placement.alternative == nil)
    }

    @Test("More days adds the friend's extra days, or keeps to the person's number")
    func moreDays() {
        let placement = place(
            on: [.monday, .tuesday, .wednesday, .thursday, .friday],
            replacing: [.monday, .wednesday, .friday]
        )

        #expect(placement.days == week([.monday: 1, .tuesday: 2, .wednesday: 3, .thursday: 4, .friday: 5]))
        #expect(placement.alternative == week([.monday: 1, .wednesday: 2, .friday: 3]))
    }

    @Test("When only some of the friend's days are needed, the best spaced are added")
    func extraDaySpacing() {
        let placement = place(on: [.tuesday, .wednesday, .friday], replacing: [.monday, .tuesday])

        // Monday, Tuesday and Friday leave gaps of 1, 3 and 3 days; with Wednesday they are 1, 1 and 5.
        #expect(Set(placement.days.keys) == [.monday, .tuesday, .friday])
    }

    @Test("Fewer days keeps the days both share, or leaves the person's routines on the rest")
    func fewerDays() {
        let placement = place(on: [.monday, .thursday], replacing: [.monday, .tuesday, .thursday, .friday])

        #expect(placement.days == week([.monday: 1, .thursday: 2]))
        #expect(
            placement.alternative == [
                .monday: Fixture.id(1), .tuesday: Self.own, .thursday: Fixture.id(2), .friday: Self.own,
            ]
        )
    }

    @Test("Fewer days without a shared one picks the best spaced")
    func fewerDaysSpacing() {
        let placement = place(on: [.wednesday, .sunday], replacing: [.monday, .tuesday, .friday])

        // Monday and Friday, and Tuesday and Friday, are both 3 and 4 days apart; the earlier pair wins.
        #expect(placement.days == week([.monday: 1, .friday: 2]))
    }

    @Test("An empty week takes the friend's days")
    func emptyWeek() {
        let placement = place(on: [.tuesday, .sunday], replacing: [])

        #expect(placement.days == week([.tuesday: 1, .sunday: 2]))
        #expect(placement.alternative == nil)
    }

    @Test("A routine the friend does twice a week counts as two days")
    func repeatedRoutine() {
        let fullBody = received(1, on: [.monday, .thursday])

        let placement = WeekPlacement([fullBody], replacing: [.tuesday: Self.own, .friday: Self.own])

        #expect(placement.days == week([.tuesday: 1, .friday: 1]))
    }

    @Test("Routines on no day are spread over the week, but left out when others have days")
    func routinesWithoutDays() {
        let saved = (1...3).map { received(UInt8($0), on: []) }
        let mixed = [received(1, on: []), received(2, on: [.friday])]

        #expect(WeekPlacement(saved, replacing: [:]).days == week([.monday: 1, .wednesday: 2, .friday: 3]))
        #expect(WeekPlacement(mixed, replacing: [:]).days == week([.friday: 2]))
    }

    @Test("Nine routines on no day fill the seven days")
    func tooManyRoutines() {
        let saved = (1...9).map { received(UInt8($0), on: []) }

        #expect(WeekPlacement(saved, replacing: [:]).days.count == Weekday.allCases.count)
    }

    /// Places routines 1, 2, 3… done on `days`, in that order, in a week with own routines on `ownDays`.
    private func place(on days: [Weekday], replacing ownDays: [Weekday]) -> WeekPlacement {
        let routines = days.enumerated().map { received(UInt8($0.offset + 1), on: [$0.element]) }
        return WeekPlacement(
            routines,
            replacing: Dictionary(uniqueKeysWithValues: ownDays.map { ($0, Self.own) })
        )
    }

    private func week(_ days: [Weekday: UInt8]) -> [Weekday: UUID] {
        days.mapValues(Fixture.id)
    }

    private func received(_ id: UInt8, on weekdays: Set<Weekday>) -> ReceivedRoutine {
        ReceivedRoutine(
            routine: Routine(id: Fixture.id(id), name: "Routine", exercises: [], revision: revision),
            weekdays: weekdays,
            isNew: true
        )
    }
}

struct ClosestMatchTests {
    private let catalog = ExerciseCatalog(ExerciseLibrary.exercises)

    @Test("A push day matches the person's push day, not their pull or leg day")
    func similarMuscles() throws {
        let sent = try routine(1, ["Barbell Bench Press", "Overhead Press", "Triceps Pushdown"])
        let pull = try routine(2, ["Barbell Row", "Lat Pulldown", "Barbell Curl"])
        let push = try routine(3, ["Dumbbell Bench Press", "Lateral Raise", "Dip", "Cable Crunch"])
        let legs = try routine(4, ["Leg Press", "Lying Leg Curl", "Standing Calf Raise"])

        #expect(sent.closestMatch(among: [pull, push, legs], in: catalog) == push)
        #expect(sent.closestMatch(among: [pull, legs], in: catalog) == nil)
    }

    @Test("Of two equally close routines, the first is suggested")
    func ties() throws {
        let sent = try routine(1, ["Barbell Bench Press"])
        let first = try routine(2, ["Push-Up"])
        let second = try routine(3, ["Dumbbell Fly"])

        #expect(sent.closestMatch(among: [first, second], in: catalog) == first)
    }

    private func routine(_ id: UInt8, _ names: [String]) throws -> Routine {
        let entries = try names.enumerated().map { index, name in
            RoutineExercise(
                id: Fixture.id(UInt8(index)),
                exerciseID: try #require(catalog.all.first { $0.name == name }).id,
                targetSets: 3,
                repRange: 8...12
            )
        }
        return Routine(id: Fixture.id(id), name: "Routine", exercises: entries, revision: try Fixture.timestamp())
    }
}
