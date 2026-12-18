import SwiftUI

/// What a new install shows before any workout is logged.
struct HistoryEmptyView: View {
    var body: some View {
        ContentUnavailableView(
            "history.empty.title",
            systemImage: "figure.strengthtraining.traditional",
            description: Text("history.empty.message")
        )
        .accessibilityIdentifier("history.empty")
    }
}

#Preview {
    HistoryEmptyView()
}
