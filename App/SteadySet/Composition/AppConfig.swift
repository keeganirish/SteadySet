import Foundation
import Settings

/// Build-time configuration, read from Info.plist (C-13).
enum AppConfig {
    private static let appGroupKey = "SteadySetAppGroup"
    private static let privacyPolicyKey = "SteadySetPrivacyPolicyURL"
    private static let safetyKey = "SteadySetSafetyURL"
    private static let sharedWorkoutKey = "SteadySetSharedWorkoutURL"
    private static let supportKey = "SteadySetSupportURL"

    /// The App Group shared with the widgets and Live Activity, where the store lives.
    static var appGroup: String {
        guard let group = Bundle.main.object(forInfoDictionaryKey: appGroupKey) as? String, !group.isEmpty else {
            preconditionFailure("\(appGroupKey) is missing from Info.plist; set APP_GROUP_IDENTIFIER in the xcconfig.")
        }
        return group
    }

    /// The public pages Settings links to; App Review requires the privacy policy to be one.
    static var settingsLinks: SettingsLinks {
        SettingsLinks(
            privacyPolicy: url(for: privacyPolicyKey),
            safety: url(for: safetyKey),
            support: url(for: supportKey)
        )
    }

    /// The web page behind links to shared workouts. Links already sent stop working if it moves.
    static var sharedWorkoutPage: URL { url(for: sharedWorkoutKey) }

    private static func url(for key: String) -> URL {
        guard let text = Bundle.main.object(forInfoDictionaryKey: key) as? String, let url = URL(string: text) else {
            preconditionFailure("\(key) is missing from Info.plist or isn't a URL.")
        }
        return url
    }

    /// The marketing version, such as 1.0.0.
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    /// Where the light or dark choice is stored. Kept on the device rather than in the profile,
    /// so a backup or another phone never changes how this one looks.
    static let appearanceKey = "settings.appearance"

    /// UI tests launch with this argument to start from an empty store every run.
    static let inMemoryStoreArgument = "--in-memory-store"
}
