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
public actor RoutineRepository: ModelActor, RoutineStore {
    /// The store it reads and writes.
    nonisolated public let modelContainer: ModelContainer
    /// Runs its work on its own model context.
    nonisolated public let modelExecutor: any ModelExecutor
    private let now: @Sendable () -> Date
    private let timeZone: TimeZone

    /// Reads and writes `modelContainer`; `now` and `timeZone` date the end of a schedule a change
    /// replaces.
    public init(modelContainer: ModelContainer, now: @escaping @Sendable () -> Date, timeZone: TimeZone) {
        self.modelContainer = modelContainer
        modelExecutor = DefaultSerialModelExecutor(modelContext: ModelContext(modelContainer))
        self.now = now
        self.timeZone = timeZone
    }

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

    /// Soft-deleted routines.
    public func deletedRoutines() throws(PersistenceError) -> [Routine] {
        let descriptor = FetchDescriptor<RoutineEntity>(predicate: #Predicate { $0.deletedAt != nil })
        return try modelContext.fetchMapped(descriptor).map { routine throws(PersistenceError) in
            try routine.domainValue()
        }
    }

    /// Validates and saves; a stale revision is skipped. The schedule a change replaces is kept
    /// in the same save, so every way of editing the plan preserves the streak earned under it.
    public func save(_ routine: Routine) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            let before = try plannedDays()
            try modelContext.stage(routine, as: RoutineEntity.self)
            guard try plannedDays() != before, try hasFinishedWorkouts() else { return }
            let now = now()
            modelContext.insert(
                PastScheduleEntity(
                    revision: routine.revision.encoded,
                    weekdays: before,
                    endedAt: now,
                    utcOffsetSeconds: timeZone.secondsFromGMT(for: now)
                )
            )
        }
    }

    /// Schedules the plan had before.
    public func pastSchedules() throws(PersistenceError) -> [PastSchedule] {
        try modelContext.fetchMapped(FetchDescriptor<PastScheduleEntity>()).map { entity throws(PersistenceError) in
            try entity.domainValue()
        }
    }

    /// Saves a schedule from a backup; one already stored is left as it is.
    public func save(_ schedule: PastSchedule) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            modelContext.insert(PastScheduleEntity(schedule))
        }
    }

    /// The live routines' days as one mask. Read from the column alone, so a routine whose
    /// exercises are damaged can't block saving another.
    private func plannedDays() throws(PersistenceError) -> Int {
        let live = FetchDescriptor<RoutineEntity>(predicate: #Predicate { $0.deletedAt == nil })
        return try modelContext.fetchMapped(live).reduce(0) { $0 | $1.weekdays }
    }

    private func hasFinishedWorkouts() throws(PersistenceError) -> Bool {
        var finished = FetchDescriptor<WorkoutEntity>(
            predicate: #Predicate { $0.endedAt != nil && $0.deletedAt == nil }
        )
        finished.fetchLimit = 1
        return try !modelContext.fetchMapped(finished).isEmpty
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
