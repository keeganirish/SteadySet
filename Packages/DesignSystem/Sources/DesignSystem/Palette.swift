import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Arlis's colours. Feature code uses these, never literals (C-11), so light and dark
/// appearance stay consistent and a brand change is one file.
public enum Palette {
    /// Deep blue: primary actions, checked-off sets, the streak ring. Lighter in dark mode
    /// so it keeps contrast against the near-black background.
    public static let accent = Color(Swatch.accent)
    /// Behind the white label of a prominent button. Darker than ``accent`` in dark mode, where
    /// white on the lighter blue is hard to read.
    public static let accentFill = Color(Swatch.accentFill)
    /// Pale blue-grey by day, near-black by night; both lean towards the accent.
    public static let background = Color(Swatch.background)
    /// Cards and rows that sit on ``background``.
    public static let surface = Color(Swatch.surface)
    /// Fill behind a checked-off set, so finished work reads at a glance.
    public static let completedSurface = Color(Swatch.completedSurface)
    /// Body text.
    public static let primaryText = Color(Swatch.primaryText)
    /// Labels, last-session hints and other supporting text.
    public static let secondaryText = Color(Swatch.secondaryText)
    /// The one panel on a screen that shows what matters now, such as today's workout or a
    /// running rest. A second panel would leave neither standing out.
    public static let panel = LinearGradient(
        colors: [Color(Swatch.panelTop), panelBase],
        startPoint: .top,
        endPoint: .bottom
    )
    /// ``panel`` where only a single colour can be used.
    public static let panelBase = Color(Swatch.panelBottom)
    /// Main text on a ``panel``.
    public static let panelText = Color(Swatch.panelText)
    /// Supporting text on a ``panel``.
    public static let panelSecondaryText = Color(Swatch.panelSecondaryText)
    /// Behind a ring or a quieter button on a ``panel``.
    public static let panelTrack = panelText.opacity(0.2)
    /// The label of a ``panel``'s main button, which is filled with ``panelText``.
    static let panelButtonText = Color(Swatch.panelButtonText)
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
