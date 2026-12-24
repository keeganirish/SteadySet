/// One palette colour as 0xRRGGBB sRGB values for light and dark appearance.
///
/// Kept apart from SwiftUI so the values can be checked for contrast in tests.
struct Swatch {
    static let accent = Self(light: 0x1F4570, dark: 0x6B9FD8)
    static let accentFill = Self(light: 0x1F4570, dark: 0x356BA8)
    static let background = Self(light: 0xF6F5F1, dark: 0x0E0F0E)
    static let surface = Self(light: 0xFFFFFF, dark: 0x1B1D1C)
    static let completedSurface = Self(light: 0xE4ECF5, dark: 0x172A40)
    static let primaryText = Self(light: 0x121413, dark: 0xF1F1EC)
    static let secondaryText = Self(light: 0x5D635F, dark: 0x9EA5A0)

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
