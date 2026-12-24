import Foundation

/// A value the person can type, checked before it's saved or synced.
///
/// The same limits are mirrored as server `CHECK` constraints (D-06), so a buggy or hostile
/// client can't store what the app itself would reject.
public protocol Validatable {
    /// Throws for the first field that breaks a rule.
    func validate() throws(ValidationError)
}

/// The field that failed validation, for the form to highlight.
public struct ValidationError: Error, Equatable, Sendable {
    /// Every field the domain validates.
    public enum Field: String, Sendable {
        case name
        case note
        case rest
        case reps
        case targetSets
        case targetReps
        case rpe
        case position
        case endedAt
        case utcOffset
        case increment
        case increaseAfter
        case deloadAfter
        case deloadPercent
        case trainingDays
        case weekdays
    }

    /// The offending field.
    public let field: Field

    /// Creates an error for `field`.
    public init(field: Field) {
        self.field = field
    }
}

/// Limits shared by validation and, via migrations, the server schema.
enum Limits {
    static let nameLength = 1...100
    static let noteLength = 0...2_000
    static let restSeconds: ClosedRange<Int64> = 0...3_600
    static let reps = 0...1_000
    static let targetSets = 1...20
    static let targetReps = 1...100
    static let rpe = 1.0...10.0
    // UTC-12 to UTC+14, the offsets in use.
    static let utcOffsetSeconds = westernmostOffset...50_400
    private static let westernmostOffset = -43_200
    static let progressionSessions = 1...10
    static let deloadPercent = 1...50
}

extension ValidationError {
    static func check(_ isValid: Bool, _ field: Field) throws(Self) {
        guard isValid else { throw ValidationError(field: field) }
    }

    static func checkName(_ name: String) throws(Self) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        try check(Limits.nameLength.contains(trimmed.count), .name)
    }

    static func checkNote(_ note: String?) throws(Self) {
        try check(Limits.noteLength.contains(note?.count ?? 0), .note)
    }

    static func checkUTCOffset(_ seconds: Int?) throws(Self) {
        try check(seconds.map(Limits.utcOffsetSeconds.contains) ?? true, .utcOffset)
    }

    static func checkTargets(sets: Int, repRange: ClosedRange<Int>, rest: Duration?) throws(Self) {
        try check(Limits.targetSets.contains(sets), .targetSets)
        try check(
            Limits.targetReps.contains(repRange.lowerBound) && Limits.targetReps.contains(repRange.upperBound),
            .targetReps
        )
        try checkRest(rest)
    }

    static func checkRest(_ rest: Duration?) throws(Self) {
        try check(rest.map { Limits.restSeconds.contains($0.components.seconds) } ?? true, .rest)
    }
}
