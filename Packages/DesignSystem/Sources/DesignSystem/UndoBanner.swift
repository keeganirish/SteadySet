import SwiftUI

/// The bar that follows a delete, offering undo for a few seconds (D-01).
public struct UndoBanner: View {
    /// How long undo stays on offer before the bar dismisses itself.
    public static let window = Duration.seconds(6)

    private let message: Text
    private let actionTitle: Text
    private let onUndo: () -> Void
    private let onDismiss: () -> Void

    /// A banner reading `message`, whose `actionTitle` button calls `onUndo`.
    public init(message: Text, actionTitle: Text, onUndo: @escaping () -> Void, onDismiss: @escaping () -> Void) {
        self.message = message
        self.actionTitle = actionTitle
        self.onUndo = onUndo
        self.onDismiss = onDismiss
    }

    /// The message, the undo button, and a timer that dismisses the banner.
    public var body: some View {
        HStack(spacing: Spacing.medium) {
            message
                .foregroundStyle(Palette.primaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onUndo) {
                actionTitle.bold()
            }
            .tint(Palette.accent)
            .frame(minHeight: Size.minimumTapTarget)
        }
        .padding(.horizontal, Spacing.large)
        .background(.regularMaterial, in: .rect(cornerRadius: Radius.medium, style: .continuous))
        .padding(Spacing.large)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .task {
            do {
                try await Task.sleep(for: Self.window)
            } catch {
                return  // Cancelled because the banner went away first.
            }
            onDismiss()
        }
    }
}
