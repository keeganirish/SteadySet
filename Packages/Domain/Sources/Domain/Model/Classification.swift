/// The main muscle group an exercise trains, used for the weekly sets-per-muscle view.
public enum MuscleGroup: String, CaseIterable, Sendable {
    case chest
    case back
    case shoulders
    case biceps
    case triceps
    case forearms
    case core
    case quadriceps
    case hamstrings
    case glutes
    case calves
    case fullBody
}

/// The heading a routine is filed under in the saved list.
public enum RoutineCategory: String, CaseIterable, Sendable {
    case push
    case pull
    case upperBody
    case lowerBody
    case fullBody
    case other
}

/// What an exercise needs, so gym profiles can filter suggestions to what's available.
public enum Equipment: String, CaseIterable, Sendable {
    case barbell
    case dumbbell
    case kettlebell
    case machine
    case cable
    case resistanceBand
    case pullUpBar
    case bench
    case bodyweight
}
