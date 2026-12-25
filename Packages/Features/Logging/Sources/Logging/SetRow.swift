import DesignSystem
import Domain
import SwiftUI

/// Which value field has the keyboard, so one Done button can end editing anywhere in the list.
struct SetField: Hashable {
    let setID: UUID
    let isWeight: Bool
}

/// One set: its number, last session's values, weight and reps, and the check-off button.
///
/// Prefilled values mean a set done as planned takes a single tap on the check.
struct SetRow: View {
    let number: Int
    let loggedSet: WorkoutSet
    let unit: WeightUnit
    let lastTime: WorkoutSet?
    /// Marks a set that beat the person's best, as it's checked off.
    let isRecord: Bool
    let focus: FocusState<SetField?>.Binding
    let onWeight: (Double) -> Void
    let onReps: (Int) -> Void
    /// `nil` hides the check, as when correcting a past workout.
    let onToggle: (() -> Void)?

    @State private var weight = 0.0
    @State private var reps = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isCompleted: Bool { loggedSet.completedAt != nil }

    var body: some View {
        layout {
            heading
            HStack(spacing: Spacing.medium) {
                valueField(weight: true)
                Text(verbatim: "×")
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityHidden(true)
                valueField(weight: false)
                if let onToggle {
                    CheckButton(isCompleted: isCompleted, number: number, action: onToggle)
                }
            }
            // Without it the heading takes half the row and squeezes out the "×".
            .layoutPriority(1)
        }
        .padding(.vertical, Spacing.xSmall)
        .listRowBackground(isCompleted ? Palette.completedSurface : Palette.surface)
        .animation(Motion.snappy, value: isCompleted)
        .animation(Motion.snappy, value: isRecord)
        .sensoryFeedback(.success, trigger: isRecord) { _, isNow in isNow }
        .onAppear(perform: syncFromSet)
        .onChange(of: loggedSet) { syncFromSet() }
        .onChange(of: focus.wrappedValue) { syncFromSet() }
    }

    /// Accessibility text sizes leave no room for the heading beside the values, so it goes above.
    private var layout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xSmall))
            : AnyLayout(HStackLayout(spacing: Spacing.medium))
    }

    @ViewBuilder private var recordBadge: some View {
        if isRecord {
            Label {
                Text("log.set.record", bundle: .module)
            } icon: {
                Image(systemName: "trophy.fill")
            }
            .labelStyle(.iconOnly)
            .font(.subheadline)
            .foregroundStyle(Palette.accent)
            .transition(.scale.combined(with: .opacity))
        }
    }

    @ViewBuilder private var lastTimeHint: some View {
        if let lastTime {
            let weight = lastTime.weight.value(in: unit)
            let symbol = Text(unit.symbolKey, bundle: .module)
            Text(
                "log.set.lastTime \(weight, format: WeightText.format) \(symbol) \(lastTime.reps)",
                bundle: .module
            )
            .font(.setHint)
            .foregroundStyle(Palette.secondaryText)
            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
            .minimumScaleFactor(Self.hintMinimumScale)
        }
    }

    // Keeps a long value such as "Last 102.5 kg × 12" on one line beside the fields.
    private static let hintMinimumScale = 0.75

    /// A note is cut to two lines so the row stays scannable mid-workout.
    private static let noteLines = 2

    private var heading: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            HStack(spacing: Spacing.xxSmall) {
                numberLabel
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.primaryText)
                recordBadge
                if let rpe = loggedSet.rpe {
                    Text("log.set.rpe \(rpe, format: .number)", bundle: .module)
                        .font(.setHint)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            lastTimeHint
            if let note = loggedSet.note {
                Text(verbatim: note)
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .lineLimit(Self.noteLines)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var numberLabel: Text {
        loggedSet.kind == .warmUp
            ? Text("log.set.warmUp \(number)", bundle: .module)
            : Text("log.set.number \(number)", bundle: .module)
    }

    /// Fields stay visible on the tint behind a checked-off set, since they can still be edited.
    private var fieldFill: Color { isCompleted ? Palette.surface : Palette.background }

    private func valueField(weight isWeight: Bool) -> some View {
        Group {
            if isWeight {
                TextField(value: $weight, format: WeightText.format) {
                    Text("log.set.weight \(Text(unit.symbolKey, bundle: .module))", bundle: .module)
                }
                .numberEntry(allowsDecimal: true)
                .onChange(of: weight) { _, newValue in
                    if Weight(newValue, unit) != loggedSet.weight { onWeight(newValue) }
                }
            } else {
                TextField(value: $reps, format: .number) {
                    Text("log.set.reps", bundle: .module)
                }
                .numberEntry(allowsDecimal: false)
                .onChange(of: reps) { _, newValue in
                    if newValue != loggedSet.reps { onReps(newValue) }
                }
            }
        }
        .focused(focus, equals: field(isWeight: isWeight))
        .font(.setValue)
        .multilineTextAlignment(.center)
        .frame(
            minWidth: Size.valueField,
            maxWidth: typeSize.isAccessibilitySize ? .infinity : Size.valueField,
            minHeight: Size.minimumTapTarget
        )
        .background(fieldFill, in: .rect(cornerRadius: Radius.medium, style: .continuous))
    }

    /// Takes values from the stored set, so a reverted save also resets what's on screen.
    ///
    /// A field being typed in is left alone until it loses focus. Pounds don't convert to whole
    /// grams and back exactly, so writing 2 lb back mid-typing would drop the point from "2.5".
    private func syncFromSet() {
        if focus.wrappedValue != field(isWeight: true), Weight(weight, unit) != loggedSet.weight {
            weight = loggedSet.weight.value(in: unit)
        }
        if focus.wrappedValue != field(isWeight: false) {
            reps = loggedSet.reps
        }
    }

    private func field(isWeight: Bool) -> SetField {
        SetField(setID: loggedSet.id, isWeight: isWeight)
    }
}

private struct CheckButton: View {
    let isCompleted: Bool
    let number: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                .font(.title)
                .foregroundStyle(isCompleted ? Palette.accent : Palette.secondaryText)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: Size.minimumTapTarget, height: Size.minimumTapTarget)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isCompleted)
        .accessibilityLabel(Text("log.set.check \(number)", bundle: .module))
        .accessibilityValue(
            isCompleted ? Text("log.set.done", bundle: .module) : Text("log.set.notDone", bundle: .module)
        )
        .accessibilityIdentifier("log.set.check")
    }
}
