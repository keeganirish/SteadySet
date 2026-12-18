import DashboardViewModels
import DesignSystem
import Domain
import SwiftUI

/// The first tab: the streak and this week, what to do next, and recent weeks at a glance.
public struct DashboardView: View {
    @Bindable private var model: DashboardModel
    private let onStart: (Routine) -> Void

    /// A dashboard driven by `model`; `onStart` begins a workout from the suggested routine.
    public init(model: DashboardModel, onStart: @escaping (Routine) -> Void) {
        self.model = model
        self.onStart = onStart
    }

    /// The cards, top to bottom in the order a person checks them.
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.large) {
                    StreakCard(
                        streak: model.streak,
                        weeklyTarget: Binding(
                            get: { model.weeklyTarget },
                            set: { target in Task { await model.setWeeklyTarget(target) } }
                        )
                    )
                    NextWorkoutCard(next: model.next, daysUntil: model.daysUntilNext, onStart: onStart)
                    WeekCalendar(weeks: model.weeks)
                }
                .padding(Spacing.large)
            }
            .background(Palette.background)
            .navigationTitle(Text("dashboard.title", bundle: .module))
            .failureAlert($model.failure)
        }
    }
}

/// The rounded surface every dashboard card sits on.
struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.large)
            .background(Palette.surface, in: .rect(cornerRadius: Radius.large, style: .continuous))
    }
}
