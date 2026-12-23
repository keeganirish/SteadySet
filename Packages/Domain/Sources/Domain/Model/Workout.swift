import Foundation

/// One training session. Its sets are separate records so each set syncs and resolves on its own.
public struct Workout: Identifiable, Hashable, Sendable, Revisioned {
    /// Stable across devices.
    public let id: UUID
    /// The routine it was started from, if any.
    public var routineID: UUID?
    /// Where it was done, if a gym profile was active.
    public var gymProfileID: UUID?
    /// When the person started it.
    public var startedAt: Date
    /// `nil` while in progress, which is how an interrupted session is found and restored.
    public var endedAt: Date?
    /// Seconds from UTC on the phone's clock when it ended, so its day stays the same after the
    /// person changes time zone; see ``end(at:in:)``. `nil` while in progress.
    public var utcOffsetSeconds: Int?
    /// The person's own words about the session.
    public var note: String?
    /// Set when the person deletes it; its sets are hidden with it.
    public var deletedAt: Date?
    /// When this version was written; see ``Revisioned``.
    public var revision: HybridTimestamp

    /// Creates a workout.
    public init(
        id: UUID,
        routineID: UUID? = nil,
        gymProfileID: UUID? = nil,
        startedAt: Date,
        endedAt: Date? = nil,
        utcOffsetSeconds: Int? = nil,
        note: String? = nil,
        deletedAt: Date? = nil,
        revision: HybridTimestamp
    ) {
        self.id = id
        self.routineID = routineID
        self.gymProfileID = gymProfileID
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.utcOffsetSeconds = utcOffsetSeconds
        self.note = note
        self.deletedAt = deletedAt
        self.revision = revision
    }

    /// Ends the workout at `date`, recording the UTC offset `timeZone` had then.
    public mutating func end(at date: Date, in timeZone: TimeZone) {
        endedAt = date
        utcOffsetSeconds = timeZone.secondsFromGMT(for: date)
    }
}

extension Workout: Validatable {
    /// Requires the end, if any, to be no earlier than the start, and a UTC offset clocks use.
    public func validate() throws(ValidationError) {
        try ValidationError.check(endedAt.map { $0 >= startedAt } ?? true, .endedAt)
        try ValidationError.checkUTCOffset(utcOffsetSeconds)
        try ValidationError.checkNote(note)
    }
}
