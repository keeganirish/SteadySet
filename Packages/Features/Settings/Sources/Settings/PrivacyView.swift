import DesignSystem
import SwiftUI

/// What Arlis stores and where it goes, in plain language. Update it in the same change as
/// anything that alters where data goes, such as sync or Apple Health.
struct PrivacyView: View {
    private struct Topic: Identifiable {
        let symbol: String
        let title: LocalizedStringKey
        let detail: LocalizedStringKey
        var id: String { symbol }
    }

    private static let topics = [
        Topic(symbol: "iphone", title: "privacy.device.title", detail: "privacy.device.detail"),
        Topic(symbol: "eye.slash", title: "privacy.tracking.title", detail: "privacy.tracking.detail"),
        Topic(symbol: "square.grid.2x2", title: "privacy.widgets.title", detail: "privacy.widgets.detail"),
        Topic(symbol: "bell", title: "privacy.notifications.title", detail: "privacy.notifications.detail"),
        Topic(symbol: "heart", title: "privacy.health.title", detail: "privacy.health.detail"),
        Topic(symbol: "person", title: "privacy.age.title", detail: "privacy.age.detail"),
        Topic(symbol: "square.and.arrow.up", title: "privacy.sharing.title", detail: "privacy.sharing.detail"),
        Topic(symbol: "doc", title: "privacy.backup.title", detail: "privacy.backup.detail"),
        Topic(symbol: "trash", title: "privacy.erase.title", detail: "privacy.erase.detail"),
    ]

    let policy: URL

    var body: some View {
        List {
            Group {
                ForEach(Self.topics) { topic in
                    row(for: topic)
                }
                Link(destination: policy) {
                    Text("privacy.policy", bundle: .module)
                }
                .accessibilityIdentifier("privacy.policy")
            }
            .listRowBackground(Palette.surface)
        }
        .screenBackground()
        .navigationTitle(Text("privacy.title", bundle: .module))
    }

    private func row(for topic: Topic) -> some View {
        Label {
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                Text(topic.title, bundle: .module)
                    .font(.headline)
                Text(topic.detail, bundle: .module)
                    .foregroundStyle(Palette.secondaryText)
            }
        } icon: {
            Image(systemName: topic.symbol)
                .foregroundStyle(Palette.accent)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Spacing.xxSmall)
    }
}
