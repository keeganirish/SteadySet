import DashboardViewModels
import Domain
import SwiftUI

extension DashboardFailure {
    var messageKey: LocalizedStringKey {
        switch self {
        case .loadFailed: "dashboard.error.load"
        case .saveFailed: "dashboard.error.save"
        case .invalidValue: "dashboard.error.invalid"
        }
    }
}

extension WeightUnit {
    var symbolKey: LocalizedStringKey {
        switch self {
        case .pounds: "unit.pounds"
        case .kilograms: "unit.kilograms"
        }
    }
}

extension View {
    /// Shows `failure` as an alert and clears it when dismissed.
    func failureAlert(_ failure: Binding<DashboardFailure?>) -> some View {
        alert(
            Text("dashboard.error.title", bundle: .module),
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
