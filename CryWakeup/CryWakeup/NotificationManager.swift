import UserNotifications

/// Requests notification authorization and fires local alerts.
///
/// Critical alerts (bypass silent mode/Do Not Disturb, forced volume) require
/// Apple to grant the `com.apple.developer.usernotifications.critical-alerts`
/// entitlement to this app's Team/App ID — see README for how to request it.
/// Until then, `criticalAlertSetting` reports `.disabled` and we fall back to
/// a normal time-sensitive notification automatically.
final class NotificationManager {
    static let shared = NotificationManager()

    private init() {}

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .sound, .badge, .criticalAlert]
        ) { _, error in
            if let error = error {
                print("Notification authorization error: \(error.localizedDescription)")
            }
        }
    }

    func sendCryAlert() {
        send(title: "😢 Baby Crying Detected", body: "CryWakeup heard sustained crying — check on your baby.")
    }

    func sendTestAlert() {
        send(title: "CryWakeup Test Alert", body: "This is what a real cry alert looks and sounds like.")
    }

    private func send(title: String, body: String) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body

            if settings.criticalAlertSetting == .enabled {
                content.sound = .defaultCritical
                content.interruptionLevel = .critical
            } else {
                content.sound = .default
                content.interruptionLevel = .timeSensitive
            }

            let request = UNNotificationRequest(
                identifier: UUID().uuidString,
                content: content,
                trigger: UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
            )
            UNUserNotificationCenter.current().add(request) { error in
                if let error = error {
                    print("Failed to schedule notification: \(error.localizedDescription)")
                }
            }
        }
    }
}
