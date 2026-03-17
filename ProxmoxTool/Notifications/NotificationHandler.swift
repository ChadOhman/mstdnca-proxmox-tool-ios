import UserNotifications

final class NotificationHandler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationHandler()
    private override init() {}

    func setup() {
        UNUserNotificationCenter.current().delegate = self
    }

    // MARK: - Foreground delivery

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    // MARK: - Notification tap handling

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        handlePayload(userInfo)
        completionHandler()
    }

    // MARK: - Payload parsing

    private func handlePayload(_ userInfo: [AnyHashable: Any]) {
        guard let type = userInfo["event_type"] as? String else { return }

        Task { @MainActor in
            switch type {
            case "security_update", "reboot_required", "guest_error":
                if let guestId = userInfo["guest_id"] as? String {
                    SessionManager.shared.pendingDeepLink = .guest(id: guestId)
                } else {
                    SessionManager.shared.pendingDeepLink = .dashboard
                }
            case "service_down":
                if let guestId = userInfo["guest_id"] as? String {
                    SessionManager.shared.pendingDeepLink = .guest(id: guestId)
                } else {
                    SessionManager.shared.pendingDeepLink = .dashboard
                }
            default:
                SessionManager.shared.pendingDeepLink = .dashboard
            }
        }
    }
}
