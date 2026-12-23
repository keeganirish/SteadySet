import Foundation

/// Build-time configuration, read from Info.plist where the xcconfig files put it (C-13).
enum AppConfig {
    private static let appGroupKey = "SteadySetAppGroup"

    /// The App Group shared with the widgets and Live Activity, where the store lives.
    static var appGroup: String {
        guard let group = Bundle.main.object(forInfoDictionaryKey: appGroupKey) as? String, !group.isEmpty else {
            preconditionFailure("\(appGroupKey) is missing from Info.plist; set APP_GROUP_IDENTIFIER in the xcconfig.")
        }
        return group
    }

    /// The marketing version, such as 1.0.0.
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    /// UI tests launch with this argument to start from an empty store every run.
    static let inMemoryStoreArgument = "--in-memory-store"
}
