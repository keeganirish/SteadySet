import Foundation

/// The public web pages Settings links to, passed in so the addresses stay in the app's configuration.
public struct SettingsLinks: Sendable {
    let privacyPolicy: URL
    let support: URL

    /// Collects the addresses.
    public init(privacyPolicy: URL, support: URL) {
        self.privacyPolicy = privacyPolicy
        self.support = support
    }
}
