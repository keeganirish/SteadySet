import Domain
import Foundation
import SwiftData

/// The SwiftData-backed ``ExerciseStore``.
@ModelActor
public actor ExerciseRepository: ExerciseStore {
    /// Live stored exercises; merge with ``ExerciseLibrary`` for the full list.
    public func exercises() throws(PersistenceError) -> [Exercise] {
        let descriptor = FetchDescriptor<ExerciseEntity>(predicate: #Predicate { $0.deletedAt == nil })
        return try modelContext.fetchMapped(descriptor).map { exercise throws(PersistenceError) in
            try exercise.domainValue()
        }
    }

    /// Validates and saves; a stale revision is skipped.
    public func save(_ exercise: Exercise) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            try modelContext.stage(exercise, as: ExerciseEntity.self)
        }
    }
}

/// The SwiftData-backed ``RoutineStore``.
@ModelActor
public actor RoutineRepository: RoutineStore {
    /// Live routines by name.
    public func routines() throws(PersistenceError) -> [Routine] {
        let descriptor = FetchDescriptor<RoutineEntity>(
            predicate: #Predicate { $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.name)]
        )
        return try modelContext.fetchMapped(descriptor).map { routine throws(PersistenceError) in
            try routine.domainValue()
        }
    }

    /// Validates and saves; a stale revision is skipped.
    public func save(_ routine: Routine) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            try modelContext.stage(routine, as: RoutineEntity.self)
        }
    }
}

/// The SwiftData-backed ``ProfileStore``. Internal until the app reads the profile.
@ModelActor
actor ProfileRepository: ProfileStore {
    /// The one stored profile, if any.
    func profile() throws(PersistenceError) -> UserProfile? {
        try modelContext.fetchMapped(FetchDescriptor<UserProfileEntity>()).first?.domainValue()
    }

    /// Validates and saves; a stale revision is skipped.
    func save(_ profile: UserProfile) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            try modelContext.stage(profile, as: UserProfileEntity.self)
        }
    }
}
