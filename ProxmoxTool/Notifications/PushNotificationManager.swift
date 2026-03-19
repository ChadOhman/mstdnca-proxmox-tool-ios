import UIKit
import UserNotifications

final class PushNotificationManager: NSObject {
    static let shared = PushNotificationManager()

    private let webhookIdKey = "com.mstdn.ca.proxmoxtool.push_webhook_id"

    private override init() {}

    // MARK: - Authorization

    func requestAuthorization() async {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            if granted {
                await MainActor.run {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        } catch {
            // Authorization failure is non-fatal
        }
    }

    // MARK: - Register device token with backend

    func registerDeviceToken(_ tokenData: Data) async {
        let token = tokenData.map { String(format: "%02x", $0) }.joined()
        let webhookURL = buildWebhookURL()

        let request = PushRegisterRequest(
            url: webhookURL,
            deviceToken: token,
            platform: "ios",
            events: ["security_update", "service_down", "reboot_required", "guest_error"]
        )

        do {
            let resp: APIResponse<PushWebhook> = try await APIClient.shared.request(
                .pushRegister,
                body: request
            )
            // Persist webhook ID for future deregistration
            UserDefaults.standard.set(resp.data.id.value, forKey: webhookIdKey)
        } catch {
            // Push registration failure is non-fatal; will retry on next launch
        }
    }

    // MARK: - Deregister

    func deregister() async {
        guard let id = UserDefaults.standard.string(forKey: webhookIdKey) else { return }
        do {
            try await APIClient.shared.requestVoid(.pushDelete(id: StringOrInt(id)))
            UserDefaults.standard.removeObject(forKey: webhookIdKey)
        } catch {
            // Non-fatal
        }
    }

    // MARK: - Private

    private func buildWebhookURL() -> String {
        // For APNs, the "url" field in the webhook is used by the backend to call
        // a relay or direct APNs endpoint. Construct a placeholder that your
        // backend's push sender will recognise for the iOS platform.
        let deviceId = UIDevice.current.identifierForVendor?.uuidString ?? "unknown"
        return "apns://\(deviceId)"
    }
}
