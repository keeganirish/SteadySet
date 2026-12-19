import Domain
import Foundation

/// The latest personal record and recent weekly volume, in the person's unit, for the Recent PR
/// and Weekly volume widgets.
public struct ProgressSnapshot: Codable, Equatable, Sendable {
    /// The unit `weight` and `volume` are in.
    public enum Unit: String, Codable, Sendable {
        case kilograms, pounds
    }

    /// Which record a set made, mirroring ``PersonalRecord``.
    public enum RecordKind: String, Codable, Sendable {
        case heaviestWeight, mostRepsAtWeight, estimatedOneRepMax, setVolume
    }

    /// A record and the set that made it.
    public struct Record: Codable, Equatable, Sendable {
        /// The exercise's name.
        public let exercise: String
        /// What kind of record it was.
        public let kind: RecordKind
        /// The set's weight in ``ProgressSnapshot/unit``.
        public let weight: Double
        /// The set's reps.
        public let reps: Int
        /// When the set was completed.
        public let date: Date
    }

    /// Volume lifted in one week.
    public struct Week: Codable, Equatable, Sendable {
        /// The first day of the week.
        public let start: Date
        /// Weight times reps in ``ProgressSnapshot/unit``.
        public let volume: Double
    }

    /// The unit for every weight here.
    public let unit: Unit
    /// The most recent record, if any workout made one.
    public let record: Record?
    /// Consecutive weeks, oldest first; the last may start after today so widgets roll over to a
    /// new week at midnight without the app.
    public let weeks: [Week]

    /// The record from `record`, named `exerciseName`, and `weeks`, converted to `unit`.
    public init(record: RecentRecord?, exerciseName: String, weeks: [WeekVolume], unit: WeightUnit) {
        self.unit = unit == .kilograms ? .kilograms : .pounds
        self.record = record.flatMap { found in
            found.set.completedAt.map { date in
                Record(
                    exercise: exerciseName,
                    kind: RecordKind(found.record),
                    weight: found.set.weight.value(in: unit),
                    reps: found.set.reps,
                    date: date
                )
            }
        }
        self.weeks = weeks.map { Week(start: $0.start, volume: $0.volume(in: unit)) }
    }

    /// Up to `count` weeks ending with the one containing `date`, oldest first.
    public func weeks(endingAt date: Date, count: Int) -> [Week] {
        Array(weeks.filter { $0.start <= date }.suffix(count))
    }
}

extension ProgressSnapshot.RecordKind {
    init(_ record: PersonalRecord) {
        self =
            switch record {
            case .heaviestWeight: .heaviestWeight
            case .mostRepsAtWeight: .mostRepsAtWeight
            case .estimatedOneRepMax: .estimatedOneRepMax
            case .setVolume: .setVolume
            }
    }
}
