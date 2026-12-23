import Domain
import Foundation
import RoutinesViewModels
import SwiftUI

extension RoutineListModel.UndoableChange {
    /// What the Undo banner says happened, naming days as `calendar` does.
    func message(in calendar: Calendar) -> Text {
        switch self {
        case .deleted: Text("routines.deleted", bundle: .module)
        case .autofilled: Text("week.autofilled", bundle: .module)
        case .received: Text("received.saved", bundle: .module)
        case .planned(let weekday, _): Text("week.changed \(weekday.name(in: calendar))", bundle: .module)
        }
    }
}
