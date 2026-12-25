import SwiftUI

extension View {
    /// Puts a list or form on ``Palette/background`` instead of the system's grouped grey.
    public func screenBackground() -> some View {
        scrollContentBackground(.hidden)
            .background(Palette.background)
    }
}
