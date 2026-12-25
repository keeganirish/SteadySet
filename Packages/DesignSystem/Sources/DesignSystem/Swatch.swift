/// One palette colour as 0xRRGGBB sRGB values for light and dark appearance.
///
/// Kept apart from SwiftUI so the values can be checked for contrast in tests.
struct Swatch {
    static let accent = Self(light: 0x1F4570, dark: 0x6B9FD8)
    static let accentFill = Self(light: 0x1F4570, dark: 0x356BA8)
    static let background = Self(light: 0xF1F3F7, dark: 0x0B0E13)
    static let surface = Self(light: 0xFFFFFF, dark: 0x171C24)
    static let completedSurface = Self(light: 0xE4ECF5, dark: 0x172A40)
    static let primaryText = Self(light: 0x10141C, dark: 0xF0F3F7)
    static let secondaryText = Self(light: 0x576071, dark: 0x9BA5B4)
    static let panelTop = Self(light: 0x2A5C92, dark: 0x2F659F)
    static let panelBottom = Self(light: 0x18395F, dark: 0x1D4470)
    static let panelText = Self(light: 0xFFFFFF, dark: 0xFFFFFF)
    static let panelSecondaryText = Self(light: 0xDCE6F1, dark: 0xDCE6F1)
    static let panelButtonText = Self(light: 0x1F4570, dark: 0x1F4570)

    let light: UInt32
    let dark: UInt32

    private static let channelMaximum = 255.0
    private static let channelMask: UInt32 = 0xFF
    private static let redShift: UInt32 = 16
    private static let greenShift: UInt32 = 8

    static func red(of rgb: UInt32) -> Double { channel(rgb, shift: redShift) }
    static func green(of rgb: UInt32) -> Double { channel(rgb, shift: greenShift) }
    static func blue(of rgb: UInt32) -> Double { channel(rgb, shift: 0) }

    private static func channel(_ rgb: UInt32, shift: UInt32) -> Double {
        Double((rgb >> shift) & channelMask) / channelMaximum
    }
}
