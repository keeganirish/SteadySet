import Foundation
import Testing

@testable import DesignSystem

/// WCAG 2.2 contrast, so text stays readable in both appearances (C-18).
struct ContrastTests {
    private static let bodyTextMinimum = 4.5
    private static let largeTextMinimum = 3.0
    /// SwiftUI draws prominent button labels in white in both appearances.
    private static let buttonLabel = Swatch(light: 0xFFFFFF, dark: 0xFFFFFF)

    private static func luminance(_ rgb: UInt32) -> Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.039_28 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.212_6 * linear(Swatch.red(of: rgb)) + 0.715_2 * linear(Swatch.green(of: rgb))
            + 0.072_2 * linear(Swatch.blue(of: rgb))
    }

    private static func contrast(_ first: UInt32, _ second: UInt32) -> Double {
        let (lighter, darker) = (max(luminance(first), luminance(second)), min(luminance(first), luminance(second)))
        return (lighter + 0.05) / (darker + 0.05)
    }

    private static func contrasts(_ text: Swatch, on fill: Swatch) -> [Double] {
        [contrast(text.light, fill.light), contrast(text.dark, fill.dark)]
    }

    @Test(
        "Body text meets AA on every surface it's drawn on",
        arguments: [
            (Swatch.primaryText, Swatch.background), (.primaryText, .surface), (.primaryText, .completedSurface),
            (.secondaryText, .background), (.secondaryText, .surface), (Self.buttonLabel, .accentFill),
            (.accent, .completedSurface), (.panelButtonText, .panelText),
            (.panelText, .panelTop), (.panelText, .panelBottom),
            (.panelSecondaryText, .panelTop), (.panelSecondaryText, .panelBottom),
        ]
    )
    func bodyText(text: Swatch, fill: Swatch) {
        #expect(Self.contrasts(text, on: fill).allSatisfy { $0 >= Self.bodyTextMinimum })
    }

    @Test("Prominent buttons stand out from the surfaces they're drawn on", arguments: [Swatch.background, .surface])
    func accentFillOnSurface(surface: Swatch) {
        #expect(Self.contrasts(.accentFill, on: surface).allSatisfy { $0 >= Self.largeTextMinimum })
    }

    @Test("The accent stands out from the background enough for controls and large text")
    func accentOnBackground() {
        #expect(Self.contrasts(.accent, on: .background).allSatisfy { $0 >= Self.largeTextMinimum })
    }
}
