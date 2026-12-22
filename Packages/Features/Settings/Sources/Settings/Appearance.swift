import SwiftUI

/// Whether the app follows the device's light or dark appearance or always uses one. The raw
/// values are stored on the device, so they never change.
public enum Appearance: String, CaseIterable, Sendable {
    /// Follows the device.
    case system
    /// Always light.
    case light
    /// Always dark.
    case dark

    /// The scheme to ask SwiftUI for; `nil` leaves the choice to the device.
    public var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

extension Appearance {
    var titleKey: LocalizedStringKey {
        switch self {
        case .system: "settings.appearance.system"
        case .light: "settings.appearance.light"
        case .dark: "settings.appearance.dark"
        }
    }
}
