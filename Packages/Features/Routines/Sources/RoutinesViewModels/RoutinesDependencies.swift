import Domain
import Foundation

/// What the routine screens need from the app, injected so tests control storage, time and IDs.
public struct RoutinesDependencies: Sendable {
    let exercises: any ExerciseStore
    let routines: any RoutineStore
    let revisions: RevisionClock
    let now: @Sendable () -> Date
    let makeID: @Sendable () -> UUID

    /// Collects the dependencies.
    public init(
        exercises: any ExerciseStore,
        routines: any RoutineStore,
        revisions: RevisionClock,
        now: @escaping @Sendable () -> Date,
        makeID: @escaping @Sendable () -> UUID
    ) {
        self.exercises = exercises
        self.routines = routines
        self.revisions = revisions
        self.now = now
        self.makeID = makeID
    }
}

/// What went wrong, for the screen to explain. Nothing is half-saved in either case.
public enum RoutinesFailure: Error, Equatable, Sendable {
    /// Stored routines or exercises couldn't be read.
    case loadFailed
    /// A change couldn't be saved and was not applied.
    case saveFailed
}

/// Every exercise the person can pick, built-ins first, looked up by ID.
public struct ExerciseCatalog: Sendable {
    /// Built-ins, then the person's own by name.
    public let all: [Exercise]
    private let byID: [UUID: Exercise]

    init(_ exercises: [Exercise]) {
        all = exercises
        byID = Dictionary(exercises.map { ($0.id, $0) }) { first, _ in first }
    }

    static func load(from store: any ExerciseStore) async throws -> Self {
        Self(ExerciseLibrary.merged(with: try await store.exercises()))
    }

    /// The exercise with `id`, if it still exists.
    public subscript(id: UUID) -> Exercise? {
        byID[id]
    }
}
