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

    /// Days of My Week that were ever planned.
    public func plannedDays() throws(PersistenceError) -> [PlannedDay] {
        try modelContext.fetchMapped(FetchDescriptor<PlannedDayEntity>()).map { day throws(PersistenceError) in
            try day.domainValue()
        }
    }

    /// Dates that were ever switched to another place.
    public func switchedDays() throws(PersistenceError) -> [SwitchedDay] {
        try modelContext.fetchMapped(FetchDescriptor<SwitchedDayEntity>()).map { day throws(PersistenceError) in
            try day.domainValue()
        }
    }

    /// Live places by name.
    public func places() throws(PersistenceError) -> [GymProfile] {
        let descriptor = FetchDescriptor<GymProfileEntity>(
            predicate: #Predicate { $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.name)]
        )
        return try modelContext.fetchMapped(descriptor).map { place throws(PersistenceError) in
            try place.domainValue()
        }
    }

    /// Validates and saves; stale revisions are skipped. The schedule a change replaces is kept
    /// in the same save, so every way of editing the plan preserves the streak earned under it.
    public func save(_ changes: PlanChanges) throws(PersistenceError) {
        try modelContext.atomically { () throws(PersistenceError) in
            let before = try workoutDays()
            try stage(changes)
            guard let revision = (changes.routines.map(\.revision) + changes.days.map(\.revision)).max(),
                try workoutDays() != before, try hasFinishedWorkouts()
            else { return }
            let now = now()
            modelContext.insert(
                PastScheduleEntity(
                    PastSchedule(
                        weekdays: before,
                        endedAt: now,
                        utcOffsetSeconds: timeZone.secondsFromGMT(for: now),
                        revision: revision
                    )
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

    private func stage(_ changes: PlanChanges) throws(PersistenceError) {
        for routine in changes.routines { try modelContext.stage(routine, as: RoutineEntity.self) }
        for day in changes.days { try modelContext.stage(day, as: PlannedDayEntity.self) }
        for switched in changes.switchedDays { try modelContext.stage(switched, as: SwitchedDayEntity.self) }
        for place in changes.places { try modelContext.stage(place, as: GymProfileEntity.self) }
        for exercise in changes.exercises { try modelContext.stage(exercise, as: ExerciseEntity.self) }
    }

    /// The weekdays planned with a live routine. Routines are read by ID alone, so one whose
    /// exercises are damaged can't block saving another.
    private func workoutDays() throws(PersistenceError) -> Set<Weekday> {
        let live = FetchDescriptor<RoutineEntity>(predicate: #Predicate { $0.deletedAt == nil })
        let liveIDs = Set(try modelContext.fetchMapped(live).map(\.id))
        return Set(try plannedDays().filter { $0.routineID.map(liveIDs.contains) == true }.map(\.weekday))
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
        let descriptor = FetchDescriptor<BodyMetricEntity>(
            predicate: #Predicate { $0.deletedAt == nil },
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
