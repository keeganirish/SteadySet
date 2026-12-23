/// Why workouts couldn't be put in a link or read from one.
public enum WorkoutLinkError: Error, Equatable, Sendable {
    /// Damaged, altered or never a workout link.
    case unreadable
    /// Made by a later version of the app.
    case newerVersion
    /// Longer than messaging apps carry reliably; sending fewer routines fixes it.
    case tooLong
    /// Something a receiver would refuse, such as a routine without exercises.
    case notShareable
}
