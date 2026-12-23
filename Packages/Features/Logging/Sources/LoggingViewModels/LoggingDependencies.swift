import Domain
import Foundation

/// The alerts when a rest ends, kept behind a seam so tests can observe them.
public protocol RestAlerts: Sendable {
    /// Arranges an alert for the end of `rest` in case the app isn't on screen then.
    func schedule(_ rest: DateInterval) async
    /// Withdraws the scheduled alert, as when rest is skipped or changed.
    func cancel() async
    /// Plays the end-of-rest sound while the app is on screen.
    func play() async
}

/// What the logging screens need from the app, injected so tests control storage, time and IDs.
public struct LoggingDependencies: Sendable {
    /// The device's clock, so tests control what time it is, where, and how long waiting takes.
    public struct Time: Sendable {
        let now: @Sendable () -> Date
        let timeZone: TimeZone
        let sleep: @Sendable (Duration) async throws -> Void

        /// Collects the clock's parts. `timeZone` should follow the phone as the person travels.
        public init(
            now: @escaping @Sendable () -> Date,
            timeZone: TimeZone,
            sleep: @escaping @Sendable (Duration) async throws -> Void
        ) {
            self.now = now
            self.timeZone = timeZone
            self.sleep = sleep
        }
    }

    /// Where workouts, exercises and routines are kept, and where finished workouts are copied.
    public struct Stores: Sendable {
        let workouts: any WorkoutStore
        let exercises: any ExerciseStore
        let routines: any RoutineStore
        let health: (any HealthRecorder)?

        /// Collects the stores. `health` is `nil` where the device has no health store.
        public init(
            workouts: any WorkoutStore,
            exercises: any ExerciseStore,
            routines: any RoutineStore,
            health: (any HealthRecorder)?
        ) {
            self.workouts = workouts
            self.exercises = exercises
            self.routines = routines
            self.health = health
        }
    }

    let workouts: any WorkoutStore
    let exercises: any ExerciseStore
    let routines: any RoutineStore
    let health: (any HealthRecorder)?
    let revisions: RevisionClock
    let alerts: any RestAlerts
    let now: @Sendable () -> Date
    let timeZone: TimeZone
    let makeID: @Sendable () -> UUID
    let sleep: @Sendable (Duration) async throws -> Void
    let preferences: @Sendable () -> Preferences

    /// Collects the dependencies. `preferences` gives the person's unit and rest where nothing else sets them.
    public init(
        stores: Stores,
        revisions: RevisionClock,
        alerts: any RestAlerts,
        time: Time,
        makeID: @escaping @Sendable () -> UUID,
        preferences: @escaping @Sendable () -> Preferences
    ) {
        workouts = stores.workouts
        exercises = stores.exercises
        routines = stores.routines
        health = stores.health
        self.revisions = revisions
        self.alerts = alerts
        now = time.now
        timeZone = time.timeZone
        sleep = time.sleep
        self.makeID = makeID
        self.preferences = preferences
    }
}

/// What went wrong, for the screen to explain.
public enum LoggingFailure: Error, Equatable, Sendable {
    /// The workout or its history couldn't be read.
    case loadFailed
    /// A change couldn't be saved; the screen shows the last saved state instead.
    case saveFailed
    /// A typed weight or rep count is outside what can be lifted.
    case invalidValue
}
