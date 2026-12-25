import SwiftUI

/// The app's filled button: a capsule at least as tall as Apple's minimum hit target, which
/// gives way slightly the moment it's touched.
public struct CapsuleButtonStyle: ButtonStyle {
    /// How much a button stands out, and what it's drawn on.
    public enum Role: Sendable {
        /// The main action on a screen or card.
        case primary
        /// An action beside the main one, or one of several equal choices.
        case secondary
        /// The main action on a ``Palette/panel``.
        case panelPrimary
        /// A quieter action on a ``Palette/panel``.
        case panelSecondary
    }

    private let role: Role
    private let isCompact: Bool

    /// A capsule for `role`; `isCompact` narrows its sides where several share a row.
    public init(_ role: Role, isCompact: Bool = false) {
        self.role = role
        self.isCompact = isCompact
    }

    /// The label on its capsule.
    public func makeBody(configuration: Configuration) -> some View {
        CapsuleButton(configuration: configuration, role: role, isCompact: isCompact)
    }
}

extension ButtonStyle where Self == CapsuleButtonStyle {
    /// A filled capsule for `role`; `isCompact` narrows its sides where several share a row.
    public static func capsule(_ role: CapsuleButtonStyle.Role, isCompact: Bool = false) -> Self {
        Self(role, isCompact: isCompact)
    }
}

/// A view of its own, because a style can't read the environment.
private struct CapsuleButton: View {
    let configuration: ButtonStyleConfiguration
    let role: CapsuleButtonStyle.Role
    let isCompact: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let pressedScale = 0.97
    private static let pressedOpacity = 0.8
    private static let disabledOpacity = 0.4

    var body: some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(label)
            .padding(.horizontal, isCompact ? Spacing.medium : Spacing.xLarge)
            .frame(minWidth: Size.minimumTapTarget, minHeight: Size.minimumTapTarget)
            .background(fill, in: .capsule)
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed && !reduceMotion ? Self.pressedScale : 1)
            .opacity(opacity)
            .animation(Motion.snappy, value: configuration.isPressed)
    }

    private var opacity: Double {
        if !isEnabled { return Self.disabledOpacity }
        return configuration.isPressed ? Self.pressedOpacity : 1
    }

    private var fill: Color {
        switch role {
        case .primary: Palette.accentFill
        case .secondary: Palette.completedSurface
        case .panelPrimary: Palette.panelText
        case .panelSecondary: Palette.panelTrack
        }
    }

    private var label: Color {
        switch role {
        case .primary, .panelSecondary: Palette.panelText
        case .secondary: Palette.accent
        case .panelPrimary: Palette.panelButtonText
        }
    }
}
