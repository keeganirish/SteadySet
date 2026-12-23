import DeclaredAgeRange
import OSLog
import SwiftUI

extension View {
    /// Asks iOS for the person's age range in the places whose law makes every app ask.
    @ViewBuilder
    func requestingRequiredAgeSignal() -> some View {
        if #available(iOS 26.2, *) {
            modifier(AgeSignalRequest())
        } else {
            self
        }
    }
}

/// Requests the age range once per app version, and only where iOS says the law calls for it:
/// California's law also forbids asking anywhere it isn't required.
///
/// The answer is dropped. Nothing in the app depends on age, and an age that isn't kept can't leak.
@available(iOS 26.2, *)
private struct AgeSignalRequest: ViewModifier {
    /// The age brackets the state laws define.
    private enum Gate {
        static let teen = 13
        static let olderTeen = 16
        static let adult = 18
    }

    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "age-signal")

    @AppStorage("ageSignal.requestedVersion") private var requestedVersion = ""
    @Environment(\.requestAgeRange) private var requestAgeRange

    func body(content: Content) -> some View {
        content.task { await requestIfRequired() }
    }

    private func requestIfRequired() async {
        guard requestedVersion != AppConfig.version else { return }
        do {
            guard try await Self.isRequestRequired() else { return }
            _ = try await requestAgeRange(ageGates: Gate.teen, Gate.olderTeen, Gate.adult)
            requestedVersion = AppConfig.version
        } catch {
            // The version stays unrecorded, so the next launch asks again.
            Self.logger.error("Age range not requested: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Off the main actor because `AgeRangeService` isn't `Sendable` and checks eligibility there.
    nonisolated private static func isRequestRequired() async throws -> Bool {
        try await AgeRangeService.shared.isEligibleForAgeFeatures
    }
}
