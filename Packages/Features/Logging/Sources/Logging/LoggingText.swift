import Domain
import LoggingViewModels
import SwiftUI

extension WeightUnit {
    var symbolKey: LocalizedStringKey {
        switch self {
        case .pounds: "unit.pounds"
        case .kilograms: "unit.kilograms"
        }
    }
}

extension LoggingFailure {
    var messageKey: LocalizedStringKey {
        switch self {
        case .loadFailed: "log.error.load"
        case .saveFailed: "log.error.save"
        case .invalidValue: "log.error.invalid"
        }
    }
}

extension View {
    /// Shows `failure` as an alert and clears it when dismissed.
    public func failureAlert(_ failure: Binding<LoggingFailure?>) -> some View {
        alert(
            Text("log.error.title", bundle: .module),
            isPresented: Binding(
                get: { failure.wrappedValue != nil },
                set: { isPresented in
                    if !isPresented { failure.wrappedValue = nil }
                }
            ),
            presenting: failure.wrappedValue
        ) { _ in
            Button(role: .cancel) {
                failure.wrappedValue = nil
            } label: {
                Text("common.ok", bundle: .module)
            }
        } message: { failure in
            Text(failure.messageKey, bundle: .module)
        }
    }
}
