import SwiftUI

extension View {
    /// Shows the number pad for a field that takes a count or a weight.
    ///
    /// Kept here so feature code stays free of platform checks: `keyboardType` exists only on
    /// iOS, but packages are also built for macOS to run their tests.
    public func numberEntry(allowsDecimal: Bool) -> some View {
        #if os(iOS)
        keyboardType(allowsDecimal ? .decimalPad : .numberPad)
        #else
        self
        #endif
    }
}

extension View {
    /// Adds a button above the number pad that ends editing, since the pad has no return key.
    public func keyboardDoneButton(_ title: Text, action: @escaping () -> Void) -> some View {
        #if os(iOS)
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(action: action) {
                    title.bold()
                }
            }
        }
        #else
        self
        #endif
    }
}
