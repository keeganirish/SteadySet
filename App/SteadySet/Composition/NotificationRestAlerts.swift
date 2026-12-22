import AudioToolbox
import Foundation
import LoggingViewModels
import OSLog
import UserNotifications

/// Rest alerts through a local notification and a short chime.
///
/// The notification covers a rest that ends while SteadySet is in the background. In the
/// foreground it's suppressed and the chime plays instead, so the person never hears both.
/// Permission is asked the first time a rest starts, when the reason is obvious (P-05).
final class NotificationRestAlerts: NSObject, @unchecked Sendable {  // SAFETY: immutable, thread-safe APIs only
    private static let requestID = "rest.end"
    private static let soundName = "rest-end"
    private static let soundExtension = "wav"
    private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "rest-alerts")

    private let center = UNUserNotificationCenter.current()
    private let now: @Sendable () -> Date
    private let chime: SystemSoundID?

    init(now: @escaping @Sendable () -> Date) {
        self.now = now
        chime = Self.loadChime()
        super.init()
        center.delegate = self
    }

}

extension NotificationRestAlerts: RestAlerts {
    /// Replaces any pending alert with one at the end of `rest`. A rest can run out while the
    /// permission prompt is open; that one gets no alert.
    func schedule(_ rest: DateInterval) async {
        do {
            guard try await isAuthorized() else { return }
            let delay = rest.end.timeIntervalSince(now())
            guard delay > 0 else { return }
            let content = UNMutableNotificationContent()
            content.title = String(localized: "rest.notification.title")
            content.body = String(localized: "rest.notification.body")
            content.sound = UNNotificationSound(
                named: UNNotificationSoundName("\(Self.soundName).\(Self.soundExtension)")
            )
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
            try await center.add(UNNotificationRequest(identifier: Self.requestID, content: content, trigger: trigger))
        } catch {
            Self.logger.error("Couldn't schedule the rest alert: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Withdraws the alert, whether it's still pending or already in Notification Center.
    func cancel() {
        center.removeDeliveredNotifications(withIdentifiers: [Self.requestID])
        center.removePendingNotificationRequests(withIdentifiers: [Self.requestID])
    }

    /// Plays the chime now.
    func play() {
        guard let chime else { return }
        AudioServicesPlaySystemSound(chime)
    }

    private func isAuthorized() async throws -> Bool {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: try await center.requestAuthorization(options: [.alert, .sound])
        case .authorized, .provisional, .ephemeral: true
        case .denied: false
        @unknown default: false
        }
    }

    private static func loadChime() -> SystemSoundID? {
        guard let url = Bundle.main.url(forResource: soundName, withExtension: soundExtension) else { return nil }
        var sound: SystemSoundID = 0
        guard AudioServicesCreateSystemSoundID(url as CFURL, &sound) == kAudioServicesNoError else { return nil }
        return sound
    }
}

extension NotificationRestAlerts: UNUserNotificationCenterDelegate {
    /// Suppresses the alert while SteadySet is on screen; ``play()`` covers that case.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([])
    }
}
