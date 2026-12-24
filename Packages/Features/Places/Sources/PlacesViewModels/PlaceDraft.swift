import Domain
import Foundation

/// A place as the form holds it, before it is saved.
public struct PlaceDraft: Identifiable, Equatable, Sendable {
    /// Equipment the form offers. Bodyweight exercises can be done anywhere, so it isn't asked.
    public static let equipmentChoices = Equipment.allCases.filter { $0 != .bodyweight }

    /// The place it changes or creates.
    public let id: UUID
    /// The name as typed.
    public var name: String
    /// What the place has.
    public private(set) var equipment: Set<Equipment>

    /// The stored place with the draft's name and equipment.
    init(_ place: GymProfile) {
        id = place.id
        name = place.name
        equipment = place.equipment
    }

    /// An empty form.
    init(id: UUID) {
        self.id = id
        name = ""
        equipment = []
    }

    /// The name to save, without spaces around it.
    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// A place needs a name.
    public var canSave: Bool { !trimmedName.isEmpty }

    /// Adds `item`, or takes it away.
    public mutating func setHas(_ item: Equipment, _ has: Bool) {
        if has { equipment.insert(item) } else { equipment.remove(item) }
    }
}
