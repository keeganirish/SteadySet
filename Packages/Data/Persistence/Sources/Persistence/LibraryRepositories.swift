import Domain
import Foundation
import SwiftData

/// The SwiftData-backed ``ExerciseStore``.
@ModelActor
public actor ExerciseRepository: ExerciseStore {
    /// Every stored exercise, deleted ones included; merge with ``ExerciseLibrary`` for the full list.
    public func exercises() throws(PersistenceError) -> [Exercise] {
        try modelContext.fetchMapped(FetchDescriptor<ExerciseEntity>()).map { exercise throws(PersistenceError) in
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

/// The SwiftData-backed ``BodyMetricStore``.
@ModelActor
public actor BodyMetricRepository: BodyMetricStore {
    /// Live body weight entries, newest first.
    public func bodyWeights() throws(PersistenceError) -> [BodyMetric] {
        let bodyWeight = BodyMetricEntity.bodyWeightKind
        let descriptor = FetchDescriptor<BodyMetricEntity>(
            predicate: #Predicate { $0.deletedAt == nil && $0.kind == bodyWeight },
            sortBy: [SortDescriptor(\.measuredAt, order: .reverse)]
        )
        return try modelContext.fetchMapped(descriptor).map { metric throws(PersistenceError) in
            try metric.domainValue()
        }
    }

    /// Validates and saves; a stale revision is skipped.
    public func save(_ metric: BodyMetric) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            try modelContext.stage(metric, as: BodyMetricEntity.self)
        }
    }
}

/// The SwiftData-backed ``ProfileStore``.
@ModelActor
public actor ProfileRepository: ProfileStore {
    /// The one stored profile, if any.
    public func profile() throws(PersistenceError) -> UserProfile? {
        try modelContext.fetchMapped(FetchDescriptor<UserProfileEntity>()).first?.domainValue()
    }

    /// Validates and saves; a stale revision is skipped.
    public func save(_ profile: UserProfile) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            try modelContext.stage(profile, as: UserProfileEntity.self)
        }
    }
}
