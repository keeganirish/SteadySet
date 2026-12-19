import Domain
import SwiftUI

extension TrainingGoal {
    var title: LocalizedStringKey {
        switch self {
        case .muscle: "onboarding.goal.muscle"
        case .strength: "onboarding.goal.strength"
        case .athletic: "onboarding.goal.athletic"
        case .general: "onboarding.goal.general"
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .muscle: "onboarding.goal.muscle.detail"
        case .strength: "onboarding.goal.strength.detail"
        case .athletic: "onboarding.goal.athletic.detail"
        case .general: "onboarding.goal.general.detail"
        }
    }
}

extension TrainingExperience {
    var title: LocalizedStringKey {
        switch self {
        case .new: "onboarding.experience.new"
        case .experienced: "onboarding.experience.experienced"
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .new: "onboarding.experience.new.detail"
        case .experienced: "onboarding.experience.experienced.detail"
        }
    }
}

extension EquipmentTier {
    var title: LocalizedStringKey {
        switch self {
        case .fullGym: "onboarding.equipment.fullGym"
        case .dumbbells: "onboarding.equipment.dumbbells"
        case .bodyweight: "onboarding.equipment.bodyweight"
        }
    }

    var detail: LocalizedStringKey {
        switch self {
        case .fullGym: "onboarding.equipment.fullGym.detail"
        case .dumbbells: "onboarding.equipment.dumbbells.detail"
        case .bodyweight: "onboarding.equipment.bodyweight.detail"
        }
    }
}

extension WeightUnit {
    var title: LocalizedStringKey {
        switch self {
        case .pounds: "onboarding.units.pounds"
        case .kilograms: "onboarding.units.kilograms"
        }
    }
}
