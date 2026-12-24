import Domain
import Foundation
import Testing

struct SharedWorkoutLinkTests {
    /// "Push" on Monday: bench press for 3 sets of 8 to 12 with 3 minutes of rest. Assembled outside
    /// the app, with zlib's checksum.
    private static let firstVersion = "AQEEUHVzaAIBAQMIBLUBPvOlkQ"

    private let link: SharedWorkoutLink
    private let bench: SharedMovement
    private let sled = SharedMovement.custom(
        CustomMovement(name: "Sled Push", muscleGroup: .quadriceps, equipment: .machine)
    )

    init() throws {
        link = SharedWorkoutLink(page: try Self.url())
        bench = .builtIn(try #require(ExerciseLibrary.exercises.first).id)
    }

    @Test("A link opens as the workouts that were sent")
    func roundTrip() throws {
        let sent = SharedWorkouts(routines: [
            routine("Push Day 💪", on: [.monday, .thursday], [entry(bench), entry(sled, rest: .seconds(3_600))]),
            routine("Beine & Gesäß", [entry(sled, sets: 20, reps: 1...100, rest: .zero)]),
        ])

        #expect(try link.workouts(in: link.url(for: sent)) == sent)
    }

    @Test("A link made by the first version still opens, so sent links never stop working")
    func firstVersionLink() throws {
        let received = try open(Self.firstVersion)

        #expect(received == SharedWorkouts(routines: [routine("Push", on: [.monday], [entry(bench)])]))
    }

    @Test("Changing or cutting any character makes the link unreadable")
    func damagedLinks() throws {
        let url = try link.url(for: SharedWorkouts(routines: [routine("Push", [entry(bench), entry(sled)])]))
        let packed = Array(try #require(url.fragment))

        for index in packed.indices.dropLast() {
            var changed = packed
            changed[index] = changed[index] == "A" ? "B" : "A"
            #expect(throws: WorkoutLinkError.unreadable) { try open(String(changed)) }
            #expect(throws: WorkoutLinkError.unreadable) { try open(String(packed.prefix(index))) }
        }
    }

    @Test("Only links to the sharing page are read")
    func foreignPages() throws {
        let others = [
            try Self.url(scheme: "http", fragment: Self.firstVersion),
            try Self.url(host: "example.org", fragment: Self.firstVersion),
            try Self.url(path: "/", fragment: Self.firstVersion),
        ]

        for url in others {
            #expect(throws: WorkoutLinkError.unreadable) { try link.workouts(in: url) }
        }
    }

    @Test(
        "Links with nothing readable after # or with too much are refused",
        arguments: [nil, "", "%00", "A", String(repeating: "A", count: SharedWorkoutLink.maximumLength + 1)]
    )
    func unreadable(_ packed: String?) throws {
        let url = try Self.url(fragment: packed)

        #expect(throws: WorkoutLinkError.unreadable) { try link.workouts(in: url) }
    }

    @Test("More workouts than a message carries reliably are refused before sending")
    func tooLong() {
        let name = String(repeating: "W", count: 100)
        let exercise = SharedMovement.custom(CustomMovement(name: name, muscleGroup: .back, equipment: .cable))
        let workouts = SharedWorkouts(routines: [routine(name, Array(repeating: entry(exercise), count: 20))])

        #expect(throws: WorkoutLinkError.tooLong) { try link.url(for: workouts) }
    }

    @Test("A link carries one routine for each day of the week and no more")
    func routineLimit() throws {
        let week = Weekday.allCases.map { routine("Push", on: [$0], [entry(bench)]) }

        #expect(try link.workouts(in: link.url(for: SharedWorkouts(routines: week))).routines.count == week.count)
        #expect(throws: WorkoutLinkError.tooLong) {
            try link.url(for: SharedWorkouts(routines: week + [routine("Push", [entry(bench)])]))
        }
    }

    @Test("A long link has a dash after every 64 characters, or Messages would cut it")
    func linkBreaks() throws {
        let sent = SharedWorkouts(routines: [routine("Push", Array(repeating: entry(sled), count: 40))])
        let packed = Array(try #require(link.url(for: sent).fragment))
        let breaks = Array(stride(from: 64, to: packed.count, by: 65))

        #expect(breaks.count > 1)
        #expect(breaks.allSatisfy { packed[$0] == "-" })
        #expect(try open(String(packed)) == sent)
        for index in breaks {
            var changed = packed
            changed[index] = "A"
            #expect(throws: WorkoutLinkError.unreadable) { try open(String(changed)) }
        }
    }

    private func open(_ packed: String) throws -> SharedWorkouts {
        try link.workouts(in: Self.url(fragment: packed))
    }

    private static func url(
        scheme: String = "https",
        host: String = "example.com",
        path: String = "/workout/",
        fragment: String? = nil
    ) throws -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.path = path
        components.fragment = fragment
        return try #require(components.url)
    }

    private func routine(
        _ name: String,
        on weekdays: Set<Weekday> = [],
        _ exercises: [SharedExercise]
    ) -> SharedRoutine {
        SharedRoutine(name: name, weekdays: weekdays, exercises: exercises)
    }

    private func entry(
        _ movement: SharedMovement,
        sets: Int = 3,
        reps: ClosedRange<Int> = 8...12,
        rest: Duration? = .seconds(180)
    ) -> SharedExercise {
        SharedExercise(movement: movement, targetSets: sets, repRange: reps, rest: rest)
    }
}
