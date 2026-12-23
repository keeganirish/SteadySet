import DesignSystem
import Domain
import RoutinesViewModels
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Shows what a link would say about each routine, so the person sees it before sending.
struct ShareRoutinesView: View {
    let model: ShareRoutinesModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                section("share.myWeek", choices: model.planned)
                section("share.saved", choices: model.saved)
                Section {
                } footer: {
                    Text("share.contents", bundle: .module)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.background)
            .navigationTitle(Text("share.title", bundle: .module))
            .toolbar { doneButton }
            .safeAreaInset(edge: .bottom) { ShareLinkBar(result: model.result) }
        }
        .tint(Palette.accent)
    }

    private var doneButton: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button {
                dismiss()
            } label: {
                Text("common.done", bundle: .module)
            }
            .accessibilityIdentifier("share.done")
        }
    }

    @ViewBuilder private func section(_ title: LocalizedStringKey, choices: [ShareRoutinesModel.Choice]) -> some View {
        if !choices.isEmpty {
            Section {
                ForEach(choices) { choice in
                    ShareChoiceRow(choice: choice, isSelected: model.selection.contains(choice.id)) {
                        model.toggle(choice.id)
                    }
                }
            } header: {
                Text(title, bundle: .module)
            }
        }
    }
}

private struct ShareChoiceRow: View {
    let choice: ShareRoutinesModel.Choice
    let isSelected: Bool
    let onToggle: () -> Void
    @Environment(\.calendar) private var calendar

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: Spacing.medium) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Palette.accent : Palette.secondaryText)
                    .imageScale(.large)
                    .accessibilityHidden(true)
                contents
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var contents: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text(verbatim: choice.shared.name)
                .font(.headline)
                .foregroundStyle(Palette.primaryText)
            if !choice.shared.weekdays.isEmpty {
                Text(verbatim: days)
                    .font(.subheadline)
                    .foregroundStyle(Palette.primaryText)
            }
            // Never shortened: a name cut off here would still be sent.
            Text(verbatim: choice.exerciseNames.formatted(.list(type: .and)))
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var days: String {
        Weekday.mondayFirst.filter(choice.shared.weekdays.contains)
            .map { calendar.standaloneWeekdaySymbols[$0.rawValue - 1] }
            .formatted(.list(type: .and))
    }
}

/// Copy Link and Share for the chosen routines, or why there is no link.
private struct ShareLinkBar: View {
    let result: Result<URL, WorkoutLinkError>?
    @State private var copied: URL?

    var body: some View {
        Group {
            switch result {
            case .success(let url): buttons(for: url)
            case .failure(.tooLong): Text("share.error.tooLong", bundle: .module)
            case .failure: Text("share.error.failed", bundle: .module)
            case nil: Text("share.error.empty", bundle: .module)
            }
        }
        .foregroundStyle(Palette.primaryText)
        .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
        .padding(Spacing.large)
        .background(.bar)
    }

    // Side by side while both titles fit, stacked at large text sizes.
    private func buttons(for url: URL) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.medium) { actions(for: url) }
            VStack(spacing: Spacing.small) { actions(for: url) }
        }
    }

    @ViewBuilder private func actions(for url: URL) -> some View {
        Button {
            url.copyToPasteboard()
            copied = url
            AccessibilityNotification.Announcement(String(localized: "share.copied", bundle: .module)).post()
        } label: {
            label(copied == url ? "share.copied" : "share.copy", icon: copied == url ? "checkmark" : "link")
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("share.copy")
        ShareLink(item: url) { label("share.action", icon: "square.and.arrow.up") }
            .buttonStyle(.borderedProminent)
            .tint(Palette.accentFill)
    }

    private func label(_ title: LocalizedStringKey, icon: String) -> some View {
        Label {
            Text(title, bundle: .module)
        } icon: {
            Image(systemName: icon)
        }
        .frame(maxWidth: .infinity, minHeight: Size.minimumTapTarget)
    }
}

extension URL {
    /// Copied as text, which every app can paste. Package tests also build this on macOS, without a pasteboard.
    func copyToPasteboard() {
        #if canImport(UIKit)
        UIPasteboard.general.string = absoluteString
        #endif
    }
}
