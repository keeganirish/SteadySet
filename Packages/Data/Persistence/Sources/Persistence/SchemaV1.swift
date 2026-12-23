import Foundation
import SwiftData

/// The first on-disk schema. Frozen once shipped: any change adds `SchemaV2` and a migration
/// stage with a test (A-07), so an update can never silently drop a logged set.
///
/// Every value is stored in a plain column type: enums by raw value, weights in grams and
/// revisions as their sortable text, so the store never depends on how Swift encodes a type.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }

    static var models: [any PersistentModel.Type] {
        [
            ExerciseEntity.self,
            RoutineEntity.self,
            PlannedDayEntity.self,
            SwitchedDayEntity.self,
            PastScheduleEntity.self,
            WorkoutEntity.self,
            WorkoutSetEntity.self,
            BodyMetricEntity.self,
            GymProfileEntity.self,
            UserProfileEntity.self,
        ]
    }

    @Model
    final class ExerciseEntity {
        @Attribute(.unique) var id: UUID
        var name: String
        var muscleGroup: String
        var equipment: String
        var weightUnit: String?
        var defaultRestSeconds: Int?
        var deletedAt: Date?
        var revision: String

        init(id: UUID, name: String, muscleGroup: String, equipment: String, revision: String) {
            self.id = id
            self.name = name
            self.muscleGroup = muscleGroup
            self.equipment = equipment
            self.revision = revision
        }
    }

    @Model
    final class RoutineEntity {
        @Attribute(.unique) var id: UUID
        var name: String
        /// JSON, because a routine's exercises sync and resolve as one record with it.
        var exercises: Data
        /// One bit per weekday, bit 0 for Sunday, so a schedule is a single column on the server too.
        var weekdays: Int = 0
        var category: String?
        var gymProfileID: UUID?
        var versionOf: UUID?
        var deletedAt: Date?
        var revision: String

        init(id: UUID, name: String, exercises: Data, revision: String) {
            self.id = id
            self.name = name
            self.exercises = exercises
            self.revision = revision
        }
    }

    @Model
    final class PlannedDayEntity {
        /// Numbered as `Weekday` numbers them, 1 for Sunday.
        @Attribute(.unique) var weekday: Int
        var routineID: UUID?
        var revision: String

        init(weekday: Int, revision: String) {
            self.weekday = weekday
            self.revision = revision
        }
    }

    @Model
    final class SwitchedDayEntity {
        /// `CalendarDay` text, such as "2026-12-23".
        @Attribute(.unique) var day: String
        var gymProfileID: UUID?
        var revision: String

        init(day: String, revision: String) {
            self.day = day
            self.revision = revision
        }
    }

    @Model
    final class PastScheduleEntity {
        /// Written once and never changed, so its revision identifies it.
        @Attribute(.unique) var revision: String
        /// Same bit layout as `RoutineEntity.weekdays`.
        var weekdays: Int
        var endedAt: Date
        var utcOffsetSeconds: Int

        init(revision: String, weekdays: Int, endedAt: Date, utcOffsetSeconds: Int) {
            self.revision = revision
            self.weekdays = weekdays
            self.endedAt = endedAt
            self.utcOffsetSeconds = utcOffsetSeconds
        }
    }

    @Model
    final class WorkoutEntity {
        @Attribute(.unique) var id: UUID
        var routineID: UUID?
        var gymProfileID: UUID?
        var startedAt: Date
        var endedAt: Date?
        var utcOffsetSeconds: Int?
        var note: String?
        var deletedAt: Date?
        var revision: String

        init(id: UUID, startedAt: Date, revision: String) {
            self.id = id
            self.startedAt = startedAt
            self.revision = revision
        }
    }

    @Model
    final class WorkoutSetEntity {
        @Attribute(.unique) var id: UUID
        var workoutID: UUID
        var exerciseID: UUID
        var position: Int
        var kind: String
        var reps: Int
        var grams: Int
        var rpe: Double?
        var note: String?
        var completedAt: Date?
        var deletedAt: Date?
        var revision: String

        init(id: UUID, workoutID: UUID, exerciseID: UUID, kind: String, revision: String) {
            self.id = id
            self.workoutID = workoutID
            self.exerciseID = exerciseID
            self.position = 0
            self.kind = kind
            self.reps = 0
            self.grams = 0
            self.revision = revision
        }
    }

    @Model
    final class BodyMetricEntity {
        @Attribute(.unique) var id: UUID
        var grams: Int
        var measuredAt: Date
        var deletedAt: Date?
        var revision: String

        init(id: UUID, grams: Int, measuredAt: Date, revision: String) {
            self.id = id
            self.grams = grams
            self.measuredAt = measuredAt
            self.revision = revision
        }
    }

    @Model
    final class GymProfileEntity {
        @Attribute(.unique) var id: UUID
        var name: String
        /// Raw values, sorted so equal sets store identically.
        var equipment: [String]
        var deletedAt: Date?
        var revision: String

        init(id: UUID, name: String, equipment: [String], revision: String) {
            self.id = id
            self.name = name
            self.equipment = equipment
            self.revision = revision
        }
    }

    @Model
    final class UserProfileEntity {
        @Attribute(.unique) var id: UUID
        var weightUnit: String
        var activeGymProfileID: UUID?
        var defaultRestSeconds: Int?
        var trainingGoal: String?
        var trainingExperience: String?
        var trainingTier: String?
        /// Same bit layout as `RoutineEntity.weekdays`.
        var trainingWeekdays: Int = 0
        var hasPullUpBar = false
        var hasFinishedOnboarding = false
        var revision: String

        init(id: UUID, weightUnit: String, revision: String) {
            self.id = id
            self.weightUnit = weightUnit
            self.revision = revision
        }
    }
}
