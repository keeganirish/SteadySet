/// Something that leaves the tabs or widgets out of date.
enum AppChange: String, CaseIterable {
    case launched
    case cameForward
    case leftApp
    case workoutStartedOrEnded
    case workoutScreenClosed
    case backupRestored
    case setupRevisited
    case placesClosed
    case workoutsReceived

    /// A part of the app that keeps what it read until told to read again.
    enum Part: CaseIterable {
        case settings
        case summary
        case bodyWeight
        case routines
        case history
        case widgets
        case preferences
    }

    /// The parts to read again, in order.
    var outdatedParts: [Part] {
        switch self {
        case .launched: [.widgets]
        // The day may have changed since the summary was worked out.
        case .cameForward: [.summary]
        // Routine edits reach the widgets when the person leaves the app.
        case .leftApp: [.widgets]
        // Saved from a link, perhaps onto My Week.
        case .workoutsReceived: [.routines, .summary, .widgets]
        // The streak and what's due next change.
        case .workoutStartedOrEnded: [.summary, .widgets]
        // The tab underneath doesn't reappear when the cover closes, so it would keep old
        // targets, and an end time corrected in the recap can move the workout to another day.
        case .workoutScreenClosed: [.routines, .history, .summary, .widgets]
        // A deleted place takes its versions of routines with it.
        case .placesClosed: [.summary, .routines, .widgets]
        // Either can add routines and change the unit. Preferences come first because body weight
        // and the widgets convert to the unit held there.
        case .backupRestored, .setupRevisited:
            [.preferences, .settings, .summary, .bodyWeight, .routines, .history, .widgets]
        }
    }
}
