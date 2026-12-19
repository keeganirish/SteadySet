import Domain
import Foundation

/// The latest personal record and recent weekly volume, in the person's unit, for the Recent PR
/// and Weekly volume widgets.
public struct ProgressSnapshot: Codable, Equatable, Sendable {
    /// The unit `weight` and `volume` are in.
    enum Unit: String, Codable, Sendable {
        case kilograms, pounds
    }

    /// Which record a set made, mirroring ``PersonalRecord``.
    enum RecordKind: String, Codable, Sendable {
        case heaviestWeight, mostRepsAtWeight, estimatedOneRepMax, setVolume
    }

    /// A record and the set that made it.
    struct Record: Codable, Equatable, Sendable {
        /// The exercise's name.
        let exercise: String
        /// What kind of record it was.
        let kind: RecordKind
        /// The set's weight in ``ProgressSnapshot/unit``.
        let weight: Double
        /// The set's reps.
        let reps: Int
        /// When the set was completed.
        let date: Date
    }

    /// Volume lifted in one week.
    struct Week: Codable, Equatable, Sendable {
        /// The first day of the week.
        let start: Date
        /// Weight times reps in ``ProgressSnapshot/unit``.
        let volume: Double
    }

    /// The unit for every weight here.
    let unit: Unit
    /// The most recent record, if any workout made one.
    let record: Record?
    /// Consecutive weeks, oldest first; the last may start after today so widgets roll over to a
    /// new week at midnight without the app.
    let weeks: [Week]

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
    func weeks(endingAt date: Date, count: Int) -> [Week] {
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
