import Foundation
import UserNotifications

@MainActor
protocol NotificationRouting {
    func notifyJobFailed(title: String, reason: String) async
    func notifyChoiceNeeded() async
}

@MainActor
final class NotificationRouter: NotificationRouting {
    private var permissionRequested = false

    func notifyJobFailed(title: String, reason: String) async {
        await post(title: "\(title) failed", body: reason)
    }

    func notifyChoiceNeeded() async {
        await post(title: "A download needs a choice", body: "")
    }

    private func post(title: String, body: String) async {
        await requestPermissionIfNeeded()

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil
        )
        try? await UNUserNotificationCenter.current().add(request)
    }

    private func requestPermissionIfNeeded() async {
        guard !permissionRequested else { return }
        permissionRequested = true
        _ = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert])
    }
}
