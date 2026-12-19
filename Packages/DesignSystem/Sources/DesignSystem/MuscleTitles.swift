import Domain
import SwiftUI

extension MuscleGroup {
    /// The group's name, the same wherever a feature shows it.
    public var title: Text {
        Text(titleKey, bundle: .module)
    }

    private var titleKey: LocalizedStringKey {
        switch self {
        case .chest: "muscle.chest"
        case .back: "muscle.back"
        case .shoulders: "muscle.shoulders"
        case .biceps: "muscle.biceps"
        case .triceps: "muscle.triceps"
        case .forearms: "muscle.forearms"
        case .core: "muscle.core"
        case .quadriceps: "muscle.quadriceps"
        case .hamstrings: "muscle.hamstrings"
        case .glutes: "muscle.glutes"
        case .calves: "muscle.calves"
        case .fullBody: "muscle.fullBody"
        }
    }
}
