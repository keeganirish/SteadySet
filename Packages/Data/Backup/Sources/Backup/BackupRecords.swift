import Foundation

/// The backup file's JSON shape. Old backups must stay readable, so a key is never renamed or
/// removed; a breaking change bumps ``version`` and keeps a reader for the old one.
struct BackupRecords: Codable, Equatable {
    static let currentVersion = 1

    var version: Int
    var exportedAt: Date
    var profile: ProfileRecord?
    var exercises: [ExerciseRecord]
    var routines: [RoutineRecord]
    var plannedDays: [PlannedDayRecord]
    var switchedDays: [SwitchedDayRecord]
    var places: [PlaceRecord]
    var workouts: [WorkoutRecord]
    /// Missing from files written before body weight was logged.
    var bodyWeights: [BodyWeightRecord]?
    /// Missing from files written before schedule changes were kept.
    var pastSchedules: [PastScheduleRecord]?
}

extension BackupRecords {
    static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        // Readable and stable, so two backups of the same data compare equal in any diff tool.
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(date.formatted(timestampStyle))
        }
        return encoder
    }

    static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            return try timestampStyle.parse(text)
        }
        return decoder
    }

    // Fractional seconds keep set times in logging order; plain ISO 8601 would round them.
    private static let timestampStyle = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
}

// Units are spelled out in key names (grams, seconds) because people open these files in other
// tools, and enum values are their stable raw values.

struct ProfileRecord: Codable, Equatable {
    var id: UUID
    var weightUnit: String
    var activeGymProfileID: UUID?
    var defaultRestSeconds: Int?
    var training: TrainingRecord?
    var hasFinishedOnboarding: Bool
    var revision: String
}

struct TrainingRecord: Codable, Equatable {
    var goal: String
    var experience: String
    var weekdays: [Int]
    var equipment: String
    var hasPullUpBar: Bool
}

struct ExerciseRecord: Codable, Equatable {
    var id: UUID
    var name: String
    var muscleGroup: String
    var equipment: String
    var weightUnit: String?
    var defaultRestSeconds: Int?
    var deletedAt: Date?
    var revision: String
}

struct RoutineRecord: Codable, Equatable {
    var id: UUID
    var name: String
    var category: String?
    var gymProfileID: UUID?
    var versionOf: UUID?
    var exercises: [RoutineExerciseRecord]
    /// Missing from files written before deleted routines were included.
    var deletedAt: Date?
    var revision: String
}

struct PlannedDayRecord: Codable, Equatable {
    /// 1 for Sunday.
    var weekday: Int
    /// Missing on a rest day.
    var routineID: UUID?
    /// Missing at the default place.
    var gymProfileID: UUID?
    var revision: String
}

struct SwitchedDayRecord: Codable, Equatable {
    /// A date such as "2026-12-23".
    var day: String
    /// Missing once switched back.
    var gymProfileID: UUID?
    var revision: String
}

struct PlaceRecord: Codable, Equatable {
    var id: UUID
    var name: String
    var equipment: [String]
    var revision: String
}

struct PastScheduleRecord: Codable, Equatable {
    var weekdays: [Int]
    var endedAt: Date
    var utcOffsetSeconds: Int
    var revision: String
}

struct RoutineExerciseRecord: Codable, Equatable {
    var id: UUID
    var exerciseID: UUID
    var targetSets: Int
    var minReps: Int
    var maxReps: Int
    var targetGrams: Int?
    /// Missing when no increase was accepted, and from files written before it was kept.
    var raisedAt: Date?
    var restSeconds: Int?
    var progression: ProgressionRecord?
}

struct ProgressionRecord: Codable, Equatable {
    var increaseAfter: Int
    var incrementGrams: Int
    var deloadAfter: Int
    var deloadPercent: Int
}

struct WorkoutRecord: Codable, Equatable {
    var id: UUID
    var routineID: UUID?
    var gymProfileID: UUID?
    var startedAt: Date
    var endedAt: Date?
    /// Missing while in progress.
    var utcOffsetSeconds: Int?
    var note: String?
    var sets: [SetRecord]
    var revision: String
}

struct BodyWeightRecord: Codable, Equatable {
    var id: UUID
    var grams: Int
    var measuredAt: Date
    var revision: String
}

struct SetRecord: Codable, Equatable {
    var id: UUID
    var exerciseID: UUID
    var position: Int
    var kind: String
    var reps: Int
    var grams: Int
    var rpe: Double?
    var note: String?
    var completedAt: Date?
    var revision: String
}
