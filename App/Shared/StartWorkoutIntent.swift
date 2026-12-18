import AppIntents
import Foundation

/// Starts a routine's workout from the Today's Workout widget without opening the app.
///
/// A `LiveActivityIntent` runs in the app's process, so the database keeps a single writer
/// (ADR 0005) and the workout the app shows later is the one started here.
struct StartWorkoutIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "intent.startWorkout.title"
    static let isDiscoverable = false

    @Parameter(title: "intent.startWorkout.routine")
    var routineID: String

    init() {}

    init(routineID: UUID) {
        self.routineID = routineID.uuidString
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: routineID) {
            await WidgetActions.startWorkout?(id)
        }
        return .result()
    }
}

/// Where intents hand their work to the app. The app sets these at launch; they stay `nil` in
/// the widget extension, where these intents never run.
@MainActor
enum WidgetActions {
    /// Starts a routine's workout.
    static var startWorkout: (@MainActor (UUID) async -> Void)?
    /// Ends the current rest.
    static var skipRest: (@MainActor () async -> Void)?
}

/// The link a widget opens to bring the app to a routine's workout.
enum WorkoutLink {
    private static let scheme = "steadyset"
    private static let workoutHost = "workout"

    /// The app starts that routine's workout, or shows the one in progress.
    static func url(to routineID: UUID) -> URL? {
        var components = URLComponents()
        components.scheme = scheme
        components.host = workoutHost
        components.path = "/" + routineID.uuidString
        return components.url
    }

    /// The routine a widget link asks for; `nil` for any other URL.
    static func routineID(in url: URL) -> UUID? {
        guard url.scheme == scheme, url.host() == workoutHost else { return nil }
        return UUID(uuidString: url.lastPathComponent)
    }
}
