import Foundation

/// Every exercise the person can use, built-ins first, looked up by ID.
public struct ExerciseCatalog: Sendable {
    /// Built-ins, then the person's own by name.
    public let all: [Exercise]
    private let byID: [UUID: Exercise]

    /// A catalog of exactly `exercises`, in that order.
    public init(_ exercises: [Exercise]) {
        all = exercises
        byID = Dictionary(exercises.map { ($0.id, $0) }) { first, _ in first }
    }

    /// The built-ins merged with what `store` holds.
    public static func load(from store: any ExerciseStore) async throws -> Self {
        Self(ExerciseLibrary.merged(with: try await store.exercises()))
    }

    /// The exercise with `id`, if it still exists.
    public subscript(id: UUID) -> Exercise? {
        byID[id]
    }

    /// This catalog with `exercise` added at the end, or replaced in place if already present.
    public func adding(_ exercise: Exercise) -> Self {
        guard byID[exercise.id] == nil else {
            return Self(all.map { $0.id == exercise.id ? exercise : $0 })
        }
        return Self(all + [exercise])
    }
}
