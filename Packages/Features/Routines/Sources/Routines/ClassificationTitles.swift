import Domain
import RoutinesViewModels
import SwiftUI

extension Equipment {
    var titleKey: LocalizedStringKey {
        switch self {
        case .barbell: "equipment.barbell"
        case .dumbbell: "equipment.dumbbell"
        case .kettlebell: "equipment.kettlebell"
        case .machine: "equipment.machine"
        case .cable: "equipment.cable"
        case .resistanceBand: "equipment.resistanceBand"
        case .pullUpBar: "equipment.pullUpBar"
        case .bench: "equipment.bench"
        case .bodyweight: "equipment.bodyweight"
        }
    }
}

extension RoutineCategory {
    var titleKey: LocalizedStringKey {
        switch self {
        case .push: "category.push"
        case .pull: "category.pull"
        case .upperBody: "category.upperBody"
        case .lowerBody: "category.lowerBody"
        case .fullBody: "category.fullBody"
        case .other: "category.other"
        }
    }
}

extension RoutinesFailure {
    var messageKey: LocalizedStringKey {
        switch self {
        case .loadFailed: "routines.error.load"
        case .saveFailed: "routines.error.save"
        case .invalidValue: "routines.error.invalid"
        }
    }
}

extension View {
    /// Shows `failure` as an alert and clears it when dismissed.
    func failureAlert(_ failure: Binding<RoutinesFailure?>) -> some View {
        alert(
            Text("routines.error.title", bundle: .module),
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

extension WeightUnit {
    var symbolKey: LocalizedStringKey {
        switch self {
        case .pounds: "unit.pounds"
        case .kilograms: "unit.kilograms"
        }
    }
}
