import Foundation
import UserNotifications

final class NotificationService: NSObject {
    static let shared = NotificationService()
    private override init() { super.init() }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(
            options: [.alert, .badge, .sound]
        ) { _, _ in }
        UNUserNotificationCenter.current().delegate = self
    }

    func scheduleMessageNotification(from sender: String, preview: String, chatId: String) {
        let content = UNMutableNotificationContent()
        content.title = sender
        content.body = preview
        content.sound = .default
        content.badge = 1
        content.userInfo = ["chatId": chatId]
        content.categoryIdentifier = "MESSAGE"

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "msg_\(UUID().uuidString)",
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }

    func scheduleCallNotification(from caller: String) {
        let content = UNMutableNotificationContent()
        content.title = "Входящий звонок"
        content.body = caller
        content.sound = UNNotificationSound(named: UNNotificationSoundName("call_ringtone"))
        content.categoryIdentifier = "CALL"

        let request = UNNotificationRequest(
            identifier: "call_\(UUID().uuidString)",
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    func clearBadge() {
        UNUserNotificationCenter.current().setBadgeCount(0)
    }
}

extension NotificationService: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler handler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        handler([.banner, .sound, .badge])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler handler: @escaping () -> Void
    ) {
        handler()
    }
}
