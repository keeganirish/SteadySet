import DashboardViewModels
import DesignSystem
import Domain
import SwiftUI

/// The first tab: a missed routine to make up, the routine due next, the streak, this week, and
/// this week's sets per muscle group, and body weight.
public struct DashboardView: View {
    @Bindable private var model: DashboardModel
    private let bodyWeight: BodyWeightModel
    private let onStart: (Routine) -> Void
    private let onSwitchPlace: (Routine, Date) -> Void
    @State private var isLoggingWeight = false

    /// A summary driven by `model` and `bodyWeight`; `onStart` begins a workout from the routine
    /// the person picked, and `onSwitchPlace` offers another place for a routine on a date.
    public init(
        model: DashboardModel,
        bodyWeight: BodyWeightModel,
        onStart: @escaping (Routine) -> Void,
        onSwitchPlace: @escaping (Routine, Date) -> Void
    ) {
        self.model = model
        self.bodyWeight = bodyWeight
        self.onStart = onStart
        self.onSwitchPlace = onSwitchPlace
    }

    /// The cards, in the order a person acts on them.
    public var body: some View {
        NavigationStack {
            ScrollView {
                cards
                    .padding(Spacing.large)
                    .animation(Motion.smooth, value: model.missed?.day)
            }
            .background(Palette.background)
            .navigationTitle(Text("dashboard.title", bundle: .module))
            .failureAlert($model.failure)
            .task {
                await model.load()
                await bodyWeight.load()
            }
            .sheet(isPresented: $isLoggingWeight) { BodyWeightView(model: bodyWeight) }
        }
    }
}

extension DashboardView {
    private var cards: some View {
        VStack(spacing: Spacing.large) {
            if let missed = model.missed {
                MissedCard(routine: missed.routine, day: missed.day, onStart: onStart) {
                    model.dismissMissed()
                }
                .transition(.opacity)
            }
            NextRoutineCard(
                next: model.next,
                daysUntil: model.daysUntilNext,
                place: model.nextPlace?.place,
                onStart: onStart
            ) { routine in
                if let day = model.nextPlace?.day { onSwitchPlace(routine, day) }
            }
            StreakCard(streak: model.streak, progress: model.weekProgress)
            WeekCard(week: model.week)
            if !model.muscleSets.isEmpty {
                MuscleSetsCard(tally: model.muscleSets)
            }
            BodyWeightCard(model: bodyWeight) { isLoggingWeight = true }
        }
    }
}

/// The rounded surface every summary card sits on.
struct Card<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.large)
            .background(Palette.surface, in: .rect(cornerRadius: Radius.large, style: .continuous))
    }
}
