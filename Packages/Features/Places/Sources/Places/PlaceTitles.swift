import Domain
import PlacesViewModels
import SwiftUI

extension Equipment {
    /// The name in the person's language.
    var localizedName: String {
        switch self {
        case .barbell: String(localized: "equipment.barbell", bundle: .module)
        case .dumbbell: String(localized: "equipment.dumbbell", bundle: .module)
        case .kettlebell: String(localized: "equipment.kettlebell", bundle: .module)
        case .machine: String(localized: "equipment.machine", bundle: .module)
        case .cable: String(localized: "equipment.cable", bundle: .module)
        case .resistanceBand: String(localized: "equipment.resistanceBand", bundle: .module)
        case .pullUpBar: String(localized: "equipment.pullUpBar", bundle: .module)
        case .bench: String(localized: "equipment.bench", bundle: .module)
        case .bodyweight: String(localized: "equipment.bodyweight", bundle: .module)
        }
    }
}

extension PlacesFailure {
    var messageKey: LocalizedStringKey {
        switch self {
        case .loadFailed: "places.error.load"
        case .saveFailed: "places.error.save"
        }
    }
}

extension View {
    /// Shows `failure` as an alert and clears it when dismissed.
    func failureAlert(_ failure: Binding<PlacesFailure?>) -> some View {
        alert(
            Text("places.error.title", bundle: .module),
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
