import UserNotifications
import Observation

@MainActor
@Observable
class NotificationService {
    // Request permission — call only when user creates first price alert (not at launch).
    // Stores granted status in UserDefaults key "notifications.authorized".
    func requestAuthorization() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .notDetermined else { return }
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        UserDefaults.standard.set(granted, forKey: "notifications.authorized")
    }

    // Schedule an immediate (1-second) local notification for a triggered PriceAlert.
    // Silently no-ops if authorization has not been granted.
    func scheduleImmediate(for alert: PriceAlert) {
        let content = UNMutableNotificationContent()
        content.title = "Price Alert: \(alert.assetSymbol)"
        let direction = alert.direction == "above" ? "above" : "below"
        content.body = "\(alert.assetSymbol) crossed \(direction) \(String(format: "%.2f", alert.targetPrice))"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(identifier: alert.id.uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }
}
