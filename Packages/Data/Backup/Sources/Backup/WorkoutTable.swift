import Domain
import Foundation

/// Finished workouts as comma-separated values, one row per set, oldest first.
struct WorkoutTable {
    static let header = ["Date", "Workout", "Exercise", "Set Type", "Weight", "Unit", "Reps", "RPE", "Note"]
    private static let separator = ","
    private static let lineBreak = "\r\n"
    private static let quote = "\""
    private static let needsQuoting: Set<Character> = [",", "\"", "\n", "\r"]
    // A spreadsheet runs a cell starting with one of these as a formula, so a note like
    // "=HYPERLINK(...)" could act when the file is opened.
    private static let formulaStarts: Set<Character> = ["=", "+", "-", "@", "\t", "\r"]
    private static let formulaEscape = "'"
    private static let maximumDecimals = 2
    private static let number = FloatingPointFormatStyle<Double>(locale: Locale(identifier: "en_US_POSIX"))
        .precision(.fractionLength(0...maximumDecimals))
        .grouping(.never)

    let routineNames: [UUID: String]
    let catalog: ExerciseCatalog
    let unit: WeightUnit
    /// The person's zone, so an evening workout is dated the day they did it.
    let timeZone: TimeZone

    /// The row for `set` of `workout`. Weights use the exercise's own unit, else the person's.
    func row(for set: WorkoutSet, in workout: Workout) -> [String] {
        let exercise = catalog[set.exerciseID]
        let unit = exercise?.weightUnit ?? unit
        return [
            workout.startedAt.formatted(Date.ISO8601FormatStyle(timeZoneSeparator: .colon, timeZone: timeZone)),
            workout.routineID.flatMap { routineNames[$0] } ?? "",
            exercise?.name ?? "",
            set.kind.rawValue,
            set.weight.value(in: unit).formatted(Self.number),
            unit.rawValue,
            String(set.reps),
            set.rpe?.formatted(Self.number) ?? "",
            set.note ?? "",
        ]
    }

    /// `rows` as UTF-8 text, each field quoted where it must be.
    static func data(_ rows: [[String]]) -> Data {
        let lines = rows.map { $0.map(field).joined(separator: separator) }
        return Data((lines.joined(separator: lineBreak) + lineBreak).utf8)
    }

    static func field(_ value: String) -> String {
        let safe = value.first.map(formulaStarts.contains) == true ? formulaEscape + value : value
        guard safe.contains(where: needsQuoting.contains) else { return safe }
        return quote + safe.replacingOccurrences(of: quote, with: quote + quote) + quote
    }
}
