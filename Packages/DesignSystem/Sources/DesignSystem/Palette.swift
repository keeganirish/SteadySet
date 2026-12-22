import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// SteadySet's colours. Feature code uses these, never literals (C-11), so light and dark
/// appearance stay consistent and a brand change is one file.
public enum Palette {
    /// Deep evergreen: primary actions, checked-off sets, the streak ring. Lighter in dark mode
    /// so it keeps contrast against the near-black background.
    public static let accent = Color(Swatch.accent)
    /// Behind the white label of a prominent button. Darker than ``accent`` in dark mode, where
    /// white on the lighter green is hard to read.
    public static let accentFill = Color(Swatch.accentFill)
    /// Off-white by day, near-black by night; warmer than pure white and black.
    public static let background = Color(Swatch.background)
    /// Cards and rows that sit on ``background``.
    public static let surface = Color(Swatch.surface)
    /// Fill behind a checked-off set, so finished work reads at a glance.
    public static let completedSurface = Color(Swatch.completedSurface)
    /// Body text.
    public static let primaryText = Color(Swatch.primaryText)
    /// Labels, last-session hints and other supporting text.
    public static let secondaryText = Color(Swatch.secondaryText)
}

extension Color {
    /// A colour that follows the system appearance.
    init(_ swatch: Swatch) {
        let (light, dark) = (swatch.light, swatch.dark)
        #if canImport(UIKit)
        self.init(
            uiColor: UIColor { traits in
                UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
            }
        )
        #else
        self.init(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
                return NSColor(rgb: isDark ? dark : light)
            }
        )
        #endif
    }
}

#if canImport(UIKit)
extension UIColor {
    convenience init(rgb: UInt32) {
        self.init(
            red: Swatch.red(of: rgb),
            green: Swatch.green(of: rgb),
            blue: Swatch.blue(of: rgb),
            alpha: 1
        )
    }
}
#else
extension NSColor {
    convenience init(rgb: UInt32) {
        self.init(
            srgbRed: Swatch.red(of: rgb),
            green: Swatch.green(of: rgb),
            blue: Swatch.blue(of: rgb),
            alpha: 1
        )
    }
}
#endif
