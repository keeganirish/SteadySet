import Domain
import Foundation

extension BodyMetricEntity {
    private static let bodyWeightKind = "bodyWeight"

    convenience init(_ metric: BodyMetric) {
        self.init(id: metric.id, kind: "", value: 0, measuredAt: metric.measuredAt, revision: "")
        update(from: metric)
    }

    func update(from metric: BodyMetric) {
        switch metric.measurement {
        case .bodyWeight(let weight):
            kind = Self.bodyWeightKind
            value = weight.grams
        case .circumference(let site, let millimetres):
            kind = site.rawValue
            value = millimetres
        }
        measuredAt = metric.measuredAt
        deletedAt = metric.deletedAt
        revision = metric.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> BodyMetric {
        let measurement: BodyMeasurement =
            kind == Self.bodyWeightKind
            ? .bodyWeight(try Column.weight(value, record: id))
            : .circumference(try Column.decode(kind, as: BodySite.self, record: id), millimetres: value)
        return BodyMetric(
            id: id,
            measurement: measurement,
            measuredAt: measuredAt,
            deletedAt: deletedAt,
            revision: try Column.revision(revision, record: id)
        )
    }
}

extension GymProfileEntity {
    convenience init(_ gym: GymProfile) {
        self.init(id: gym.id, name: gym.name, equipment: [], revision: "")
        update(from: gym)
    }

    func update(from gym: GymProfile) {
        name = gym.name
        equipment = gym.equipment.map(\.rawValue).sorted()
        deletedAt = gym.deletedAt
        revision = gym.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> GymProfile {
        var available: Set<Equipment> = []
        for raw in equipment {
            available.insert(try Column.decode(raw, as: Equipment.self, record: id))
        }
        return GymProfile(
            id: id,
            name: name,
            equipment: available,
            deletedAt: deletedAt,
            revision: try Column.revision(revision, record: id)
        )
    }
}

extension UserProfileEntity {
    convenience init(_ profile: UserProfile) {
        self.init(id: profile.id, weightUnit: "", revision: "")
        update(from: profile)
    }

    func update(from profile: UserProfile) {
        weightUnit = profile.weightUnit.rawValue
        activeGymProfileID = profile.activeGymProfileID
        defaultRestSeconds = profile.defaultRest?.wholeSeconds
        trainingGoal = profile.training?.goal.rawValue
        trainingExperience = profile.training?.experience.rawValue
        trainingTier = profile.training?.tier.rawValue
        trainingWeekdays = profile.training.map { WeekdayMask.encode($0.weekdays) } ?? 0
        hasPullUpBar = profile.training?.hasPullUpBar ?? false
        hasFinishedOnboarding = profile.hasFinishedOnboarding
        revision = profile.revision.encoded
    }

    func domainValue() throws(PersistenceError) -> UserProfile {
        UserProfile(
            id: id,
            weightUnit: try Column.decode(weightUnit, as: WeightUnit.self, record: id),
            activeGymProfileID: activeGymProfileID,
            defaultRest: defaultRestSeconds.map { .seconds($0) },
            training: try training(),
            hasFinishedOnboarding: hasFinishedOnboarding,
            revision: try Column.revision(revision, record: id)
        )
    }

    /// The goal column marks a stored answer set; a missing experience or tier beside it is
    /// corruption, not a skipped answer.
    private func training() throws(PersistenceError) -> TrainingProfile? {
        guard let trainingGoal else { return nil }
        return TrainingProfile(
            goal: try Column.decode(trainingGoal, as: TrainingGoal.self, record: id),
            experience: try Column.decode(trainingExperience ?? "", as: TrainingExperience.self, record: id),
            weekdays: WeekdayMask.decode(trainingWeekdays),
            tier: try Column.decode(trainingTier ?? "", as: EquipmentTier.self, record: id),
            hasPullUpBar: hasPullUpBar
        )
    }
}
