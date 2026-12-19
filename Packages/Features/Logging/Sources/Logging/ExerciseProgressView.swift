import Charts
import DesignSystem
import Domain
import LoggingViewModels
import SwiftUI

/// One exercise's results over time, opened from a past workout.
struct ExerciseProgressView: View {
    @State private var model: ExerciseProgressModel
    private let title: String

    /// `model` is kept for the screen's lifetime, so a redraw of the parent doesn't reload it.
    init(model: ExerciseProgressModel, title: String) {
        _model = State(initialValue: model)
        self.title = title
    }

    var body: some View {
        List {
            Section {
                Picker(selection: $model.metric) {
                    ForEach(ProgressMetric.allCases, id: \.self) { metric in
                        Text(metric.titleKey, bundle: .module).tag(metric)
                    }
                } label: {
                    Text("progress.metric", bundle: .module)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .accessibilityIdentifier("progress.metric")
            }
            if !model.points.isEmpty {
                Section {
                    chart
                } header: {
                    bestLabel
                }
                sessionList
            }
        }
        .scrollContentBackground(.hidden)
        .background(Palette.background)
        .overlay { emptyState }
        .navigationTitle(Text(verbatim: title))
        .task { await model.load() }
        .failureAlert($model.failure)
    }

    private var chart: some View {
        Chart(model.points) { point in
            LineMark(
                x: .value(Text("progress.date", bundle: .module), point.date, unit: .day),
                y: .value(Text(model.metric.titleKey, bundle: .module), point.value)
            )
            PointMark(
                x: .value(Text("progress.date", bundle: .module), point.date, unit: .day),
                y: .value(Text(model.metric.titleKey, bundle: .module), point.value)
            )
        }
        .foregroundStyle(Palette.accent)
        .frame(height: Size.progressChart)
        .padding(.vertical, Spacing.medium)
        .accessibilityIdentifier("progress.chart")
    }

    @ViewBuilder private var bestLabel: some View {
        if let best = model.best {
            Group {
                if model.metric == .reps {
                    Text("progress.best.reps \(Int(best))", bundle: .module)
                } else {
                    Text("progress.best \(best, format: WeightText.format) \(symbol)", bundle: .module)
                }
            }
            .font(.setValue)
            .foregroundStyle(Palette.primaryText)
            .textCase(nil)
        }
    }

    private var sessionList: some View {
        Section {
            ForEach(model.recentSessions, id: \.date) { session in
                LabeledContent {
                    summary(of: session).font(.setHint)
                } label: {
                    Text(session.date, format: .dateTime.month().day().year())
                }
            }
        } header: {
            Text("progress.sessions", bundle: .module)
        }
    }

    private func summary(of session: ExerciseSession) -> Text {
        let top = session.topWeight.value(in: model.unit)
        return Text("progress.session \(top, format: WeightText.format) \(symbol) \(session.reps)", bundle: .module)
    }

    private var symbol: Text {
        Text(model.unit.symbolKey, bundle: .module)
    }

    @ViewBuilder private var emptyState: some View {
        if model.hasLoaded, model.points.isEmpty {
            ContentUnavailableView {
                Text("progress.empty.title", bundle: .module)
            } description: {
                Text("progress.empty.message", bundle: .module)
            }
        }
    }
}

extension ProgressMetric {
    var titleKey: LocalizedStringKey {
        switch self {
        case .estimatedOneRepMax: "progress.metric.estimatedOneRepMax"
        case .topWeight: "progress.metric.topWeight"
        case .volume: "progress.metric.volume"
        case .reps: "progress.metric.reps"
        }
    }
}
